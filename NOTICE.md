# Notice and credits

UniqCore is a fork of the QBCore Framework and its official resources
(https://github.com/qbcore-framework), licensed under the GNU General Public License v3.0.

## What was changed

- Resource names `qb-*` were renamed to `uq-*`, the `QBCore` object and `QBCore:*` events to `UQCore` / `UQCore:*`
- Upstream README links, CI folders and branding were replaced
- Added: Qbox bridge resource `qbx_core` (parts copied from https://github.com/Qbox-project/qbx_core, GPL-3.0; see docs/QBOX.md)
- Added: legacy event bridge (`shared/compat.lua`), `provide 'qb-*'` aliases, `sql/install.sql`, `tools/uq-convert.py`, documentation

## Rules for this repository

- Every `LICENSE` file and every original copyright header must stay in place
- Files you modify should keep their original header and mention the modification
- Any distribution of UniqCore or derivative works must provide the source under GPL-3.0

Third-party resources keep their own authors and licenses; check each resource folder for its LICENSE.

## Bundled libraries and maps (source: qbcore-fivem mirror of the former QBCore repositories)

| Folder | License in source repository |
|---|---|
| `[uq]/uq-crypto`, `uq-truckerjob`, `uq-fitbit` | GPL-3.0 |
| `[uq-libs]/PolyZone` | MIT (mkafrin) |
| `[uq-libs]/menuv` | GPL-3.0 (ThymonA) |
| `[uq-libs]/interact-sound` | MIT |
| `[uq-libs]/bob74_ipl` | MIT |
| `[uq-maps]/hospital_map` | license.md in folder |
| `[uq-libs]/progressbar`, `connectqueue`, `safecracker`; `[uq-maps]/dealer_map`, `prison_map` | **no license file in the source repository** - confirm terms with the authors before redistributing |
