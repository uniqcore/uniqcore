# Changelog

## Unreleased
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
