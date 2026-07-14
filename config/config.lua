-- config/config.lua
-- Master config for wx_dominion. Config-driven throughout: no hardcoded coords,
-- prices, or point values live outside the config/ files.
--
-- NOTE: all coordinates below are PLACEHOLDERS. Replace hq/spawns/warzone points
-- with your mapped positions before going live.

Config = {}

-- ---------------------------------------------------------------------------
-- Teams
-- ---------------------------------------------------------------------------
-- color = {r,g,b}. hq = vec4(x,y,z,heading). spawns = list of vec4 spawn points.
-- blip = blip sprite id for the HQ (0 = none).
Config.Teams = {
    blue = {
        label  = 'BLUE',
        color  = { 30, 120, 255 },
        blip   = 84,
        hq     = vec4(-1037.8, -2737.6, 20.2, 330.0),   -- placeholder: LSIA area
        spawns = {
            vec4(-1040.0, -2740.0, 20.2, 330.0),
            vec4(-1045.0, -2735.0, 20.2, 330.0),
            vec4(-1033.0, -2743.0, 20.2, 330.0),
        },
    },
    green = {
        label  = 'GREEN',
        color  = { 40, 200, 90 },
        blip   = 84,
        hq     = vec4(1853.0, 3689.0, 34.2, 210.0),     -- placeholder: Sandy Shores
        spawns = {
            vec4(1850.0, 3686.0, 34.2, 210.0),
            vec4(1856.0, 3692.0, 34.2, 210.0),
            vec4(1847.0, 3683.0, 34.2, 210.0),
        },
    },
    red = {
        label  = 'RED',
        color  = { 230, 50, 50 },
        blip   = 84,
        hq     = vec4(-140.0, 6207.0, 31.5, 45.0),      -- placeholder: Paleto Bay
        spawns = {
            vec4(-143.0, 6210.0, 31.5, 45.0),
            vec4(-137.0, 6204.0, 31.5, 45.0),
            vec4(-146.0, 6213.0, 31.5, 45.0),
        },
    },
}

-- ---------------------------------------------------------------------------
-- Scoring (Battle Points) — used from Phase 2 onward.
-- ---------------------------------------------------------------------------
Config.Scoring = {
    kill             = 5,
    headshot         = 2,   -- bonus on top of kill
    assist           = 2,
    vehicleDestroyed = 4,
    captureAssist    = 15,
    defenderKill     = 10,
    warzoneWin       = 500,
    warzoneLose      = 150,
    mvp              = 250,
    killstreaks      = { [5] = 15, [10] = 35, [15] = 60, [20] = 100 },
}

-- Starting Battle Points granted to a fresh player row.
Config.StartingPoints = 100

-- ---------------------------------------------------------------------------
-- Warzone (Phase 3).
-- ---------------------------------------------------------------------------
Config.Warzone = {
    intervalMin  = 45,
    announceLead = 180,
    holdSeconds  = 900,
    respawnSec   = 5,
    zoneShape    = 'poly',   -- 'poly' | 'radius'
    locations = {
        { name = 'Airport',       points = {}, radius = 60 },
        { name = 'Military Base',  points = {}, radius = 60 },
        -- Wind Farm, Quarry, Docks, Paleto, Power Station, Oil Field, Construction Site
    },
}

-- ---------------------------------------------------------------------------
-- Anti-abuse.
-- ---------------------------------------------------------------------------
Config.AntiAbuse = {
    switchCooldownSec  = 180,   -- min seconds between team switches
    autoBalanceGap     = 5,     -- max allowed headcount gap between teams
    spawnProtectSec    = 5,     -- invulnerability window after spawn
    afkKickSec         = 900,
    vehicleCooldownSec = 30,
}

-- ---------------------------------------------------------------------------
-- Supply drops / seasons (later phases).
-- ---------------------------------------------------------------------------
Config.SupplyDrop = {
    intervalMin = 20,
    loot = { 'ammo', 'armor', 'rpg', 'heavysniper', 'grenade', 'vehcoupon', 'doublexp' },
}

Config.Season = { durationDays = 30 }

-- ---------------------------------------------------------------------------
-- Persistence.
-- ---------------------------------------------------------------------------
Config.Persistence = {
    flushIntervalSec = 30,     -- batched dirty-flag flush cadence
    autoCreateTables = true,   -- run schema on resource start
}

-- ---------------------------------------------------------------------------
-- Debug.
-- ---------------------------------------------------------------------------
Config.Debug = true
