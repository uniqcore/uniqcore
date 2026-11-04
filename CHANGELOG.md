# Changelog

## Unreleased
- Fixed: scripts listening to `QBCore:Client:OnPlayerLoaded`, `OnPlayerUnload`, `OnPlayerUpdated`, `OnSharedUpdate(Multiple)`, `PvpHasToggled`, `VehicleInfo` and `QBCore:Server:OnPlayerUpdated` were never called, because the legacy bridge did not mirror events the core also handles. These are now mirrored (core handler still runs once). Added `tools/test-compat.py`
- Fixed: `sql/install.sql` failed on a fresh database (foreign key `player_vehicles` -> `players` between different collations, then duplicate `ADD COLUMN`). `players` now has an explicit collation and every `ALTER` is guarded, so the file can be imported more than once as documented
- Fixed: stale `AUTO_INCREMENT=N` counters from old dumps in the SQL files (new servers started ids at 4144, 325, ...)
- Added `tools/uq-migrate.py`: `scan` (compatibility report, HTML/JSON), `cfg` (server.cfg rewrite), `db` (schema diff, idempotent migration script, scoped rename of old `qb-*` names), `convert`
- docs/MIGRATION.md: replaced the blanket `REPLACE(..., 'qb-', 'uq-')` advice with the migration toolkit
- Added `qbx_core` bridge resource (`resources/[uq]/qbx_core`): Qbox server/client exports, `qbx_core:*` events,
  `@qbx_core/modules/*` (lib, playerdata, utils), multi job / gang emulation through metadata (`uq_groups`)
- uq-core client: `UQCore:Player:SetPlayerData` (and the mirrored `QBCore:Player:SetPlayerData`) now fires on every
  PlayerData update, not only on the full update (needed by `QBX.PlayerData` and many QBCore scripts)
- Added docs/QBOX.md

## 0.1.0
- Forked QBCore and all available official resources; renamed to UniqCore (`uq-`, `UQCore`)
- Renamed remaining internal identifiers (`QB.*` UI namespaces, `GetQBPlayers` -> `GetUQPlayers`, etc.)
- Added QBCore compatibility: `provide 'qb-*'` on every resource, legacy event bridge, `GetQBPlayers` alias, legacy ace permission
- Added `sql/install.sql`, `tools/uq-convert.py`, English documentation
