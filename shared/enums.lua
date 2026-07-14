-- shared/enums.lua
-- Canonical enums shared between client & server. Never hardcode these strings elsewhere.

Enums = {}

-- Team keys — MUST match the keys used in Config.Teams.
Enums.Teams = {
    BLUE  = 'blue',
    GREEN = 'green',
    RED   = 'red',
}

-- Ordered list for iteration / balancing.
Enums.TeamOrder = { 'blue', 'green', 'red' }

-- Shop categories (used from Phase 2 onward).
Enums.Categories = {
    WEAPON     = 'weapon',
    AMMO       = 'ammo',
    ATTACHMENT = 'attachment',
    UTILITY    = 'utility',
    ARMOR      = 'armor',
}

-- Warzone phases.
Enums.WarzonePhase = {
    IDLE      = 'idle',
    ANNOUNCED = 'announced',
    ACTIVE    = 'active',
    ENDED     = 'ended',
}

-- Returns true if the given string is a valid team key.
function Enums.IsTeam(team)
    return team == Enums.Teams.BLUE
        or team == Enums.Teams.GREEN
        or team == Enums.Teams.RED
end
