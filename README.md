# UniqCore

UniqCore is an open-source roleplay framework for FiveM, forked from the QBCore Framework
(GPL-3.0). It ships the full core and the complete set of standard resources under the
`uq-` prefix, with a compatibility layer so existing QBCore scripts keep working.

> Status: **v0.1.0 (pre-release)**. The rename is complete and statically checked, but the
> framework has not been through full in-game testing yet. Test on a staging server first.

## What is included

- `uq-core` - core framework (players, jobs, gangs, items, vehicles, commands, callbacks)
- 58 resources: multicharacter, spawn, inventory, HUD, target, menu, input, radial menu, banking,
  apartments, houses, garages, vehicle shop, police, ambulance, mechanic, and more
- `sql/install.sql` - one-file database install (re-runnable)
- `tools/uq-convert.py` - converts third-party QBCore resources to native UniqCore naming
- Shared NUI kit with a player-controlled theme: `uq-ui`, `ui/kit`, `uq-progressbar` (see [docs/UI.md](docs/UI.md))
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

**txAdmin:** deploy with the recipe in [`txAdminRecipe/uniqcore.yaml`](txAdminRecipe/uniqcore.yaml) (see [docs/INSTALL.md](docs/INSTALL.md)).

**Manual:**

1. Install the dependencies and database - see [docs/INSTALL.md](docs/INSTALL.md)
2. Copy `resources/[uq]` into your server's `resources` folder
3. Use `server.cfg.example` as the base for your `server.cfg`

## Requirements

- FXServer (recent recommended artifact), OneSync enabled
- MariaDB 10.5+ or MySQL 8+
- `oxmysql`, `PolyZone`, `menuv`; optional: `pma-voice`, `screenshot-basic`
- `ox_lib` only if you use the Qbox bridge (`qbx_core`)

## License and credits

UniqCore is free and open source, distributed under **GPL-3.0**, the same license as QBCore. It is not sold.
Original license files and copyright notices are preserved. See [NOTICE.md](NOTICE.md). Any fork or
derivative must stay open source under the same license. Third-party assets and libraries are listed in
[THIRD_PARTY.md](THIRD_PARTY.md). Third-party assets (for example the K4MB1 shells in
`uq-interior`) keep their own authors and terms.

## Development

`python3 tools/lint.py` runs luacheck over every resource (it rewrites FiveM-only syntax such as `+=`, backtick hashes
and `?.` in a temp copy first). The same check runs in GitHub Actions on every push and pull request.

## Security

Client requested vehicle spawning is guarded by `UQCore.Config.VehicleSpawn` (blacklist, distance, rate limit).
Hunger and thirst are ticked on the server. Report vulnerabilities privately through GitHub security advisories.
