-- server/main.lua
-- Bootstrap: config validation, DB init + flush loop, player connect/disconnect
-- hydration (standalone handshake + framework hook), team-select, spawn grants, and
-- the server-authoritative friendly-fire / spawn-protection damage hook.

-- Guards against double-hydration while a LoadPlayer SQL await is in flight.
local hydrating = {}

-- ---------------------------------------------------------------------------
-- Client → server helpers
-- ---------------------------------------------------------------------------
local function syncSelf(src)
    local ps = StateManager.GetPlayer(src)
    if not ps then return end
    TriggerClientEvent('dom:cl:syncSelf', src, {
        points = ps.points,
        level  = ps.level,
        xp     = ps.xp,
        team   = ps.team,
        streak = ps.streak,
    })
end

local function broadcastTeamState()
    TriggerClientEvent('dom:cl:teamScores', -1, {
        scores = StateManager.GetTeamScores(),
        counts = StateManager.GetTeamCounts(),
    })
end

-- ---------------------------------------------------------------------------
-- Hydration (shared by the standalone handshake and framework loaded events)
-- ---------------------------------------------------------------------------
local function hydrate(src)
    src = tonumber(src)
    if not src or src <= 0 then return end
    if StateManager.GetPlayer(src) or hydrating[src] then return end   -- already done / in flight

    -- The player may have dropped between connect and here.
    if GetPlayerName(src) == nil then return end

    hydrating[src] = true

    local ids = Bridge.GetIdentifiers(src)
    local ok, row = pcall(Persistence.LoadPlayer, ids.license, ids.discord, ids.name)
    hydrating[src] = nil

    if not ok then
        Dom.Log('main', ('hydrate FAILED for %s: %s'):format(ids.license, tostring(row)))
        return
    end

    -- Player might have dropped during the SQL await.
    if GetPlayerName(src) == nil then return end

    StateManager.CreatePlayer(src, ids, row)
    Dom.Log('main', ('hydrated %s (%s)'):format(ids.name, ids.license))

    syncSelf(src)
    TriggerClientEvent('dom:cl:openTeamSelect', src, StateManager.GetTeamCounts())
end

-- Standalone handshake: client signals readiness.
RegisterNetEvent('dom:sv:clientReady', function()
    hydrate(source)
end)

-- Framework-native readiness (ESX / QBCore / QBox), if present.
Bridge.OnPlayerReady(hydrate)

AddEventHandler('playerDropped', function()
    local src = source
    hydrating[src] = nil
    local ps = StateManager.GetPlayer(src)
    if not ps then return end

    -- Flush the final state, then free the slot. (Playtime/stats land in Phase 5.)
    Persistence.SavePlayer(ps)
    StateManager.RemovePlayer(src)
    broadcastTeamState()
    Dom.Log('main', ('player %d dropped, state saved'):format(src))
end)

-- ---------------------------------------------------------------------------
-- Team selection
-- ---------------------------------------------------------------------------

-- Resolve a spawn point for a team. Falls back to the HQ if no spawns are configured.
local function pickSpawn(team)
    local teamCfg = Config.Teams[team]
    local spawns = teamCfg and teamCfg.spawns
    if spawns and #spawns > 0 then
        return spawns[math.random(#spawns)]
    end
    return teamCfg and teamCfg.hq   -- may still be nil; caller guards
end

RegisterNetEvent('dom:sv:selectTeam', function(data)
    local src = source
    local team = data and data.team

    local ok, reason = Teams.Request(src, team)
    if not ok then
        TriggerClientEvent('dom:cl:teamSelectResult', src, { ok = false, reason = reason })
        return
    end

    local ps = StateManager.GetPlayer(src)
    if not ps then return end

    local spawn = pickSpawn(team)
    if not spawn then
        Dom.Log('main', ('no spawn/hq configured for team %s'):format(team))
        TriggerClientEvent('dom:cl:teamSelectResult', src, { ok = false, reason = 'no_spawn' })
        return
    end

    ps.spawnProtectedUntil = os.time() + Config.AntiAbuse.spawnProtectSec

    TriggerClientEvent('dom:cl:teamSelectResult', src, {
        ok        = true,
        team      = team,
        spawn     = { x = spawn.x, y = spawn.y, z = spawn.z, w = spawn.w },
        protectMs = Config.AntiAbuse.spawnProtectSec * 1000,
        loadout   = Weapons.StarterLoadout,
    })

    syncSelf(src)
    broadcastTeamState()
    Dom.Log('main', ('src %d joined team %s'):format(src, team))
end)

-- /team command re-opens the selector.
RegisterCommand('team', function(src)
    if src == 0 then return end
    if not StateManager.GetPlayer(src) then return end
    TriggerClientEvent('dom:cl:openTeamSelect', src, StateManager.GetTeamCounts())
end, false)

-- ---------------------------------------------------------------------------
-- Friendly-fire + spawn-protection damage hook (server-authoritative)
-- ---------------------------------------------------------------------------

-- Cached ent(ped) -> src map, rebuilt at most every 500ms to keep the damage hook
-- cheap under heavy fire at high player counts.
local pedCache = { at = 0, map = {} }

local function playerFromNetId(netId)
    local ent = NetworkGetEntityFromNetworkId(netId)
    if not ent or ent == 0 then return nil end

    local now = GetGameTimer()
    if now - pedCache.at > 500 then
        local m = {}
        for _, pid in ipairs(GetPlayers()) do
            local p = tonumber(pid)
            m[GetPlayerPed(p)] = p
        end
        pedCache.map, pedCache.at = m, now
    end
    return pedCache.map[ent]
end

AddEventHandler('weaponDamageEvent', function(sender, data)
    local attacker = tonumber(sender)
    if not data.hitGlobalId or data.hitGlobalId == 0 then return end

    local victim = playerFromNetId(data.hitGlobalId)
    if not victim then return end   -- hit a non-player entity; allow

    local aState = StateManager.GetPlayer(attacker)
    local vState = StateManager.GetPlayer(victim)
    if not aState or not vState then return end

    -- Spawn protection: cancel any damage to a protected victim.
    if os.time() < (vState.spawnProtectedUntil or 0) then
        CancelEvent()
        return
    end

    -- Friendly fire off: cancel same-team damage (self-damage still allowed).
    if aState.team and aState.team == vState.team and attacker ~= victim then
        CancelEvent()
        return
    end
end)

-- ---------------------------------------------------------------------------
-- Config validation (fail loud at boot instead of crashing at runtime)
-- ---------------------------------------------------------------------------
local function validateConfig()
    local problems = 0
    for _, key in ipairs(Enums.TeamOrder) do
        local t = Config.Teams[key]
        if not t then
            print(('[wx_dominion:config] ERROR: missing Config.Teams.%s'):format(key))
            problems = problems + 1
        else
            if not t.hq then
                print(('[wx_dominion:config] ERROR: team %s has no hq vec4'):format(key))
                problems = problems + 1
            end
            if not t.spawns or #t.spawns == 0 then
                print(('[wx_dominion:config] WARN: team %s has no spawns; falling back to hq'):format(key))
            end
        end
    end
    if problems > 0 then
        print(('[wx_dominion:config] %d config error(s) found — fix config/config.lua'):format(problems))
    end
end

-- ---------------------------------------------------------------------------
-- Boot
-- ---------------------------------------------------------------------------
AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end

    math.randomseed(os.time())
    validateConfig()
    Bridge.Announce()
    Persistence.EnsureTables()

    -- Batched dirty-row flush loop.
    CreateThread(function()
        local ms = Config.Persistence.flushIntervalSec * 1000
        while true do
            Wait(ms)
            Persistence.FlushAll()
        end
    end)

    Dom.Log('main', 'wx_dominion server started')
end)

-- Flush everything on resource stop / server shutdown.
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, ps in pairs(StateManager.AllPlayers()) do
        Persistence.SavePlayer(ps)
    end
    Dom.Log('main', 'flushed all state on stop')
end)
