-- wx_dominion — database schema (MariaDB / MySQL).
-- Tables are also auto-created on resource start (Config.Persistence.autoCreateTables),
-- but this file lets you provision manually.

CREATE TABLE IF NOT EXISTS dom_players (
  license VARCHAR(64) PRIMARY KEY,
  discord VARCHAR(32), name VARCHAR(64),
  level INT DEFAULT 1, xp INT DEFAULT 0, prestige INT DEFAULT 0,
  points_lifetime BIGINT DEFAULT 0,
  points INT DEFAULT 0,                      -- live battle-point balance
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
