-- server/teams.lua
-- Team selection, auto-balance, and switch-cooldown enforcement. Server-authoritative:
-- the client only requests a team; this module decides whether it is allowed.

Teams = {}

-- Returns true if joining `team` would keep the headcount gap within the configured
-- auto-balance limit. `movingFrom` is the player's current team (or nil for a first join).
local function balanceAllows(team, movingFrom)
    local counts = StateManager.GetTeamCounts()

    -- Simulate the move.
    if movingFrom and counts[movingFrom] then
        counts[movingFrom] = counts[movingFrom] - 1
    end
    counts[team] = (counts[team] or 0) + 1

    local maxCount, minCount
    for _, key in ipairs(Enums.TeamOrder) do
        local c = counts[key]
        if maxCount == nil or c > maxCount then maxCount = c end
        if minCount == nil or c < minCount then minCount = c end
    end

    return (maxCount - minCount) <= Config.AntiAbuse.autoBalanceGap
end

-- Returns the team key with the fewest players (deterministic tiebreak by TeamOrder).
function Teams.SmallestTeam()
    local counts = StateManager.GetTeamCounts()
    return Util.MinKeyByOrder(counts, Enums.TeamOrder)
end

-- Validate and apply a team selection request.
-- Returns: ok(boolean), reason(string|nil).
function Teams.Request(src, team)
    local ps = StateManager.GetPlayer(src)
    if not ps then return false, 'no_state' end

    if not Enums.IsTeam(team) then
        return false, 'invalid_team'
    end

    -- Already on this team → no-op success.
    if ps.team == team then
        return true, nil
    end

    -- Switch cooldown (does not apply to the first-ever selection).
    if ps.team ~= nil then
        -- Warzone lock: no switching mid-event (Phase 3 sets phase to ACTIVE).
        if StateManager.Warzone().phase == Enums.WarzonePhase.ACTIVE then
            return false, 'warzone_locked'
        end

        local elapsed = os.time() - ps.lastTeamSwitch
        local cd = Config.AntiAbuse.switchCooldownSec
        if elapsed < cd then
            return false, ('cooldown:%d'):format(cd - elapsed)
        end
    end

    -- Auto-balance gate.
    if not balanceAllows(team, ps.team) then
        return false, 'unbalanced'
    end

    StateManager.SetTeam(src, team)
    ps.lastTeamSwitch = os.time()
    return true, nil
end
