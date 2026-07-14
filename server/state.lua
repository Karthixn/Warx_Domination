-- server/state.lua
-- In-memory StateManager. Single source of truth for live server state.
-- Persistence layer reads dirty PlayerState rows and flushes them to MySQL.

-- Shared server namespace / logging (first server script to load defines it).
Dom = Dom or {}

function Dom.Log(tag, msg)
    if Config and Config.Debug then
        print(('[wx_dominion:%s] %s'):format(tag, msg))
    end
end

StateManager = {}

-- src (number) -> player state table
local PlayerState = {}

-- team key -> aggregate
local TeamState = {
    blue  = { count = 0, score = 0 },
    green = { count = 0, score = 0 },
    red   = { count = 0, score = 0 },
}

-- Warzone runtime state (Phase 3 drives this; declared here so all modules share it).
local WarzoneState = {
    phase         = Enums.WarzonePhase.IDLE,
    locationIndex = nil,
    owner         = nil,
    dominanceSec  = 0,
    contested     = false,
    endsResolvedAt = nil,
}

-- ---------------------------------------------------------------------------
-- Player state
-- ---------------------------------------------------------------------------

-- Create the in-memory state for a connecting player from a DB row (or defaults).
function StateManager.CreatePlayer(src, identifiers, row)
    row = row or {}
    PlayerState[src] = {
        src                = src,
        license            = identifiers.license,
        discord            = identifiers.discord,
        name               = identifiers.name,
        team               = nil,                      -- set on team select
        points             = row.points or Config.StartingPoints,
        level              = row.level or 1,
        xp                 = row.xp or 0,
        prestige           = row.prestige or 0,
        streak             = 0,
        lastTeamSwitch     = 0,                          -- os.time() of last switch
        spawnProtectedUntil = 0,
        loadout            = {},
        session            = { kills = 0, deaths = 0, captures = 0, joinedAt = os.time() },
        dirty              = false,
    }
    return PlayerState[src]
end

function StateManager.GetPlayer(src)
    return PlayerState[src]
end

function StateManager.RemovePlayer(src)
    local ps = PlayerState[src]
    if ps and ps.team and TeamState[ps.team] then
        TeamState[ps.team].count = math.max(0, TeamState[ps.team].count - 1)
    end
    PlayerState[src] = nil
end

function StateManager.AllPlayers()
    return PlayerState
end

-- Mark a player row for the next persistence flush.
function StateManager.MarkDirty(src)
    local ps = PlayerState[src]
    if ps then ps.dirty = true end
end

-- ---------------------------------------------------------------------------
-- Team state
-- ---------------------------------------------------------------------------

-- Move a player from their current team (if any) to newTeam, keeping counts in sync.
function StateManager.SetTeam(src, newTeam)
    local ps = PlayerState[src]
    if not ps then return false end

    if ps.team and TeamState[ps.team] then
        TeamState[ps.team].count = math.max(0, TeamState[ps.team].count - 1)
    end

    ps.team = newTeam
    if TeamState[newTeam] then
        TeamState[newTeam].count = TeamState[newTeam].count + 1
    end
    return true
end

function StateManager.GetTeamCounts()
    return {
        blue  = TeamState.blue.count,
        green = TeamState.green.count,
        red   = TeamState.red.count,
    }
end

function StateManager.GetTeamScores()
    return {
        blue  = TeamState.blue.score,
        green = TeamState.green.score,
        red   = TeamState.red.score,
    }
end

function StateManager.AddTeamScore(team, amount)
    if TeamState[team] then
        TeamState[team].score = TeamState[team].score + amount
    end
end

-- ---------------------------------------------------------------------------
-- Warzone state
-- ---------------------------------------------------------------------------

function StateManager.Warzone()
    return WarzoneState
end
