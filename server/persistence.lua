-- server/persistence.lua
-- oxmysql load/save. Auto-creates tables on start, hydrates player rows on connect,
-- and flushes dirty rows on a batched timer + on disconnect.

Persistence = {}

local SCHEMA = [[
CREATE TABLE IF NOT EXISTS dom_players (
  license VARCHAR(64) PRIMARY KEY,
  discord VARCHAR(32), name VARCHAR(64),
  level INT DEFAULT 1, xp INT DEFAULT 0, prestige INT DEFAULT 0,
  points_lifetime BIGINT DEFAULT 0,
  points INT DEFAULT 0,
  created TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  last_seen TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS dom_stats (
  license VARCHAR(64) PRIMARY KEY,
  kills INT DEFAULT 0, deaths INT DEFAULT 0,
  wins INT DEFAULT 0, losses INT DEFAULT 0, captures INT DEFAULT 0,
  longest_streak INT DEFAULT 0, playtime_sec BIGINT DEFAULT 0,
  fav_weapon VARCHAR(48), fav_vehicle VARCHAR(48),
  FOREIGN KEY (license) REFERENCES dom_players(license) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS dom_missions (
  license VARCHAR(64), mission_id VARCHAR(48), type ENUM('daily','weekly'),
  progress INT DEFAULT 0, target INT, claimed TINYINT DEFAULT 0, period_key VARCHAR(16),
  PRIMARY KEY (license, mission_id, period_key)
);
CREATE TABLE IF NOT EXISTS dom_seasons (
  season_id INT AUTO_INCREMENT PRIMARY KEY,
  started TIMESTAMP, ends TIMESTAMP, active TINYINT DEFAULT 1
);
CREATE TABLE IF NOT EXISTS dom_season_stats (
  season_id INT, license VARCHAR(64),
  points INT DEFAULT 0, kills INT DEFAULT 0, wins INT DEFAULT 0, captures INT DEFAULT 0,
  PRIMARY KEY (season_id, license)
);
]]

-- Run the schema (idempotent). Each statement is executed separately because
-- oxmysql query does not run multi-statement batches by default.
function Persistence.EnsureTables()
    if not Config.Persistence.autoCreateTables then return end
    for stmt in SCHEMA:gmatch('(CREATE TABLE.-;)') do
        MySQL.query.await(stmt)
    end
    Dom.Log('persistence', 'tables ensured')
end

-- Load (or create) a player's persisted row. Returns the row table for hydration.
function Persistence.LoadPlayer(license, discord, name)
    local row = MySQL.single.await(
        'SELECT level, xp, prestige, points FROM dom_players WHERE license = ?',
        { license }
    )

    if not row then
        MySQL.insert.await(
            'INSERT INTO dom_players (license, discord, name, points) VALUES (?, ?, ?, ?)',
            { license, discord, name, Config.StartingPoints }
        )
        MySQL.insert.await(
            'INSERT INTO dom_stats (license) VALUES (?)',
            { license }
        )
        Dom.Log('persistence', ('created new player row for %s'):format(license))
        return { level = 1, xp = 0, prestige = 0, points = Config.StartingPoints }
    end

    -- Refresh mutable identity fields.
    MySQL.update('UPDATE dom_players SET discord = ?, name = ? WHERE license = ?',
        { discord, name, license })
    return row
end

-- Persist one player's mutable state. Clears the dirty flag on success.
function Persistence.SavePlayer(ps)
    if not ps or not ps.license then return end
    MySQL.update(
        'UPDATE dom_players SET level = ?, xp = ?, prestige = ?, points = ?, last_seen = CURRENT_TIMESTAMP WHERE license = ?',
        { ps.level, ps.xp, ps.prestige, ps.points, ps.license }
    )
    ps.dirty = false
end

-- Flush every dirty player row.
function Persistence.FlushAll()
    local n = 0
    for _, ps in pairs(StateManager.AllPlayers()) do
        if ps.dirty then
            Persistence.SavePlayer(ps)
            n = n + 1
        end
    end
    if n > 0 then Dom.Log('persistence', ('flushed %d dirty rows'):format(n)) end
end
