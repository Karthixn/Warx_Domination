# WAR-X: DOMINION (`wx_dominion`)

Standalone, server-authoritative three-team competitive PvP for FiveM. 24/7 open team
war with a periodic **Warzone** control-zone event layered on top.

## Status

**Phase 0 + Phase 1 complete** — the smallest loadable slice:

- Manifest, config skeleton, enums, shared utils
- In-memory `StateManager` (players, team aggregates, warzone state)
- oxmysql wiring: auto-create tables, load/create player row on join, batched
  dirty-flag flush every 30s + flush on disconnect/stop
- Team-select NUI (auto-opens on join), Blue / Green / Red
- Team-only spawns with fade + starter loadout
- **Friendly fire off** via a server-authoritative `weaponDamageEvent` hook
- **Auto-balance** (max headcount gap `Config.AntiAbuse.autoBalanceGap`)
- **Switch cooldown** (`switchCooldownSec`, blocked during an active Warzone)
- **Spawn protection** (`spawnProtectSec`, enforced client + server)
- `/team` command

**Hardening pass (post-audit):** empty-`spawns` crash guarded (falls back to
HQ), double-hydration race guarded (in-flight lock + pcall around SQL),
`weaponDamageEvent` ped→src lookup cached (500ms) for high player counts,
`math.randomseed` at boot, and boot-time config validation that fails loud on
missing team HQ/spawns.

See the master build plan for Phases 2–8 (points/shop, Warzone event, HUD,
levels, missions, vehicles/seasons, admin).

## Framework compatibility

Runs on **standalone, ESX, QBCore, and QBox** servers. The resource is
standalone-first — it has **no hard framework dependency** and stores its own
identity (Rockstar `license:`) and data. `bridge/framework.lua` detects which
framework (if any) is running; `server/bridge.lua` then:

- normalizes identity from native identifiers (identical across all three), and
- hooks each framework's player-loaded event (`esx:playerLoaded`,
  `QBCore:Server:OnPlayerLoaded`, `qbx_core:server:onPlayerLoaded`) as a
  redundant hydration trigger on top of the standalone client handshake.

Handlers for absent frameworks never fire, so nothing breaks on a standalone
server. **On ESX/QB/QBox, disable the framework's own spawn selector / multichar
for this server** — Dominion drives spawning through team select.

## Requirements

- [oxmysql](https://github.com/overextended/oxmysql)
- [ox_lib](https://github.com/overextended/ox_lib)
- A framework (ESX / QBCore / QBox) is **optional** — auto-detected if present.

## Install

1. Drop `wx_dominion` into your resources folder.
2. Import `install.sql` (or leave `Config.Persistence.autoCreateTables = true`).
3. Add `ensure wx_dominion` to your server.cfg (after oxmysql and ox_lib).
4. Edit `config/config.lua` — **replace the placeholder HQ / spawn coordinates**.

## Config

Everything is config-driven. No coords, prices, or point values live outside
`config/`. Set `Config.Debug = false` to silence startup logging.
