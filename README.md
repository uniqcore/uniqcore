# UniqCore

UniqCore is an open-source roleplay framework for FiveM, forked from the QBCore Framework
(GPL-3.0). It ships the full core and the complete set of standard resources under the
`uq-` prefix, with a compatibility layer so existing QBCore scripts keep working.

> Status: **v0.1.0 (pre-release)**. The rename is complete and statically checked, but the
> framework has not been through full in-game testing yet. Test on a staging server first.

## What is included

- `uq-core` - core framework (players, jobs, gangs, items, vehicles, commands, callbacks)
- 60 `uq-` resources: multicharacter, spawn, inventory, HUD, target, menu, input, radial menu, banking,
  apartments, houses, garages, vehicle shop, police, ambulance, mechanic, crypto, fitbit, trucker job and more
- `[uq-libs]`: bundled QBCore libraries (PolyZone, menuv, progressbar, connectqueue, interact-sound,
  safecracker, bob74_ipl) and `[uq-maps]`: bundled QBCore maps (dealer, hospital, prison)
- `sql/install.sql` - one-file database install (re-runnable)
- `tools/uq-convert.py` - converts third-party QBCore resources to native UniqCore naming
- Compatibility layer for QBCore scripts (see [docs/MIGRATION.md](docs/MIGRATION.md))
- `qbx_core` bridge: run Qbox (`qbx_core`) scripts on UniqCore (see [docs/QBOX.md](docs/QBOX.md))
- `es_extended` bridge: run ESX scripts on UniqCore, plus ESX migration tools (see [docs/ESX.md](docs/ESX.md))

## Naming

| QBCore | UniqCore |
|---|---|
| `qb-core`, `qb-*` resources | `uq-core`, `uq-*` |
| `QBCore` global / object | `UQCore` |
| `QBCore:Server:*`, `QBCore:Client:*` events | `UQCore:Server:*`, `UQCore:Client:*` |
| `[qb]` resource folder | `[uq]` |
| ace permission `qbadmin.join` | `uqadmin.join` (old one is still accepted) |

## Quick start

1. Install the dependencies and database - see [docs/INSTALL.md](docs/INSTALL.md)
2. Copy `resources/[uq]` into your server's `resources` folder
3. Use `server.cfg.example` as the base for your `server.cfg`

## Requirements

- FXServer (recent recommended artifact), OneSync enabled
- MariaDB 10.5+ or MySQL 8+
- `oxmysql` (not bundled); `PolyZone`, `progressbar`, `menuv` are bundled in `resources/[uq-libs]`;
  optional (not bundled): `pma-voice`, `screenshot-basic`
- `ox_lib` only if you use the Qbox bridge (`qbx_core`)

## License and credits

UniqCore is distributed under **GPL-3.0**, the same license as QBCore. Original license files and
copyright notices are preserved. See [NOTICE.md](NOTICE.md). Because of the license, the framework
source must remain open; paid add-ons, support, and hosting are separate from it.
