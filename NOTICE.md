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

## Copyright notices

The original QBCore copyright notices ("QBCore Framework, Copyright (C) 2021 Joshua Eger" and the variants that
name other authors) are kept word for word in the files that carry them. Changes made by UniqCore are listed above
and in the git history. Resources that had no LICENSE file (`es_extended`, `uq-hud`, `uq-progressbar`, `uq-ui`)
now ship the GPL-3.0 text.

Assets and libraries that are not covered by the GPL, and the ones whose terms still need to be confirmed, are
listed in [THIRD_PARTY.md](THIRD_PARTY.md).
