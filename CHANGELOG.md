# Changelog

## Unreleased
- Imported the QBCore resources that were missing: `uq-crypto` (qb-crypto, with `crypto` table in `sql/install.sql`),
  `uq-truckerjob` (qb-truckerjob) and `uq-fitbit` (qb-fitbit); all converted with `tools/uq-convert.py`, with `provide 'qb-*'` aliases
- Added bundled QBCore libraries in `resources/[uq-libs]` (PolyZone, menuv, progressbar, connectqueue, interact-sound,
  safecracker, bob74_ipl) and maps in `resources/[uq-maps]` (dealer_map, hospital_map, prison_map); see NOTICE.md for licenses
- Fixed: job reputation. `uq-truckerjob` called a removed `AddJobReputation`; it now uses the core's `AddRep('trucker', n)`.
  `uq-phone` trucker app and `/setmetadata trucker` now read/write `metadata.rep.trucker` (there is no `jobrep` metadata) and the
  missing `exports['uq-trucker']:GetTier` is provided by `uq-truckerjob` (`Config.Tiers`)
- uq-core: added `fitbit` to the default player metadata (needed by `uq-fitbit`)
- Added `es_extended` bridge resource (`resources/[uq]/es_extended`): ESX server + client API on top of uq-core / uq-inventory
  (`ESX.GetPlayerFromId`, full `xPlayer`, callbacks, commands, usable items, OneSync helpers, `ESX.Game`, `ESX.Streaming`,
  `ESX.UI.Menu` registry, `esx:*` events, `@es_extended/imports.lua` and `locale.lua`); `black_money` account; optional
  read-only `users` / `owned_vehicles` views (`sql/esx_compat_views.sql`)
- `tools/uq-migrate.py`: `esx-scan`, `esx-cfg`, `esx-jobs`, `esx-items`, `esx-db` (characters, inventory, loadout, vehicles,
  identifier rewrite of other ESX tables). Tests: `tools/test-esx-bridge.py`, `tools/test-esx-migrate.py`
- Added docs/ESX.md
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
