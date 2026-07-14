-- client/main.lua
-- Client bootstrap: signal readiness, spawn on team join, apply the starter loadout,
-- manage spawn-protection invulnerability, and hold the local self/team snapshot.

local Self = {
    team    = nil,
    points  = 0,
    level   = 1,
    xp      = 0,
    streak  = 0,
}
local TeamData = { scores = {}, counts = {} }

-- Expose read-only snapshots for other client modules (hud, warzone).
function DomGetSelf() return Self end
function DomGetTeamData() return TeamData end

-- ---------------------------------------------------------------------------
-- Readiness handshake
-- ---------------------------------------------------------------------------
CreateThread(function()
    -- Wait until the player session/ped exists before hydrating.
    while not NetworkIsSessionStarted() do Wait(250) end
    while not DoesEntityExist(PlayerPedId()) do Wait(100) end
    TriggerServerEvent('dom:sv:clientReady')
end)

-- ---------------------------------------------------------------------------
-- State sync from server
-- ---------------------------------------------------------------------------
RegisterNetEvent('dom:cl:syncSelf', function(data)
    Self.team   = data.team
    Self.points = data.points
    Self.level  = data.level
    Self.xp     = data.xp
    Self.streak = data.streak
end)

RegisterNetEvent('dom:cl:teamScores', function(payload)
    TeamData.scores = payload.scores or {}
    TeamData.counts = payload.counts or {}
end)

-- ---------------------------------------------------------------------------
-- Spawn + loadout
-- ---------------------------------------------------------------------------

local function applyLoadout(loadout)
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
    for _, item in ipairs(loadout or {}) do
        local hash = GetHashKey(item.name)
        GiveWeaponToPed(ped, hash, item.ammo or 0, false, false)
    end
end

local function applySpawnProtection(ms)
    if not ms or ms <= 0 then return end
    local ped = PlayerPedId()
    SetEntityInvincible(ped, true)
    SetPlayerInvincible(PlayerId(), true)
    CreateThread(function()
        Wait(ms)
        local p = PlayerPedId()
        SetEntityInvincible(p, false)
        SetPlayerInvincible(PlayerId(), false)
    end)
end

local function spawnAt(spawn, team)
    local ped = PlayerPedId()

    DoScreenFadeOut(250)
    Wait(300)

    SetEntityCoordsNoOffset(ped, spawn.x, spawn.y, spawn.z, false, false, false)
    SetEntityHeading(ped, spawn.w or 0.0)
    NetworkResurrectLocalPlayer(spawn.x, spawn.y, spawn.z, spawn.w or 0.0, true, false)
    ClearPedTasksImmediately(ped)
    SetPedMaxHealth(ped, 200)
    SetEntityHealth(ped, 200)

    -- FiveM team relationship (helps native AI / scoreboard; damage is still
    -- enforced server-side in the weaponDamageEvent hook).
    local teamIdx = ({ blue = 1, green = 2, red = 3 })[team] or 0
    SetPlayerTeam(PlayerId(), teamIdx)
    NetworkSetFriendlyFireOption(false)
    SetCanAttackFriendly(ped, false, false)

    Wait(200)
    DoScreenFadeIn(300)
end

RegisterNetEvent('dom:cl:teamSelectResult', function(res)
    if not res.ok then
        DomTeamSelectRejected(res.reason)   -- defined in client/team.lua
        return
    end

    Self.team = res.team
    DomTeamSelectAccepted()                 -- closes the NUI

    spawnAt(res.spawn, res.team)
    applyLoadout(res.loadout)
    applySpawnProtection(res.protectMs)
end)

RegisterNetEvent('dom:cl:grantLoadout', function(items)
    applyLoadout(items)
end)
