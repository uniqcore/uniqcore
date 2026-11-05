# License and credits

UniqCore is distributed under the **GNU General Public License v3.0**, the same license as the QBCore Framework it is forked from. Because of the license, the framework source must remain open; paid add-ons, support and hosting are separate from it.

## Credits

UniqCore is a fork of the [QBCore Framework](https://github.com/qbcore-framework) and its official resources. The Qbox bridge resource `qbx_core` contains parts copied from [qbx_core](https://github.com/Qbox-project/qbx_core) (GPL-3.0). Third-party resources keep their own authors and licenses, check each resource folder for its `LICENSE`. For example, `uq-target` is based on qtarget and bt-target.

## What was changed

* Resource names `qb-*` were renamed to `uq-*`; the `QBCore` object and `QBCore:*` events to `UQCore` / `UQCore:*`
* Upstream README links, CI folders and branding were replaced
* Added: the Qbox bridge `qbx_core`, the ESX bridge `es_extended`, the legacy event bridge (`shared/compat.lua`), `provide 'qb-*'` aliases, `sql/install.sql`, `tools/uq-convert.py`, `tools/uq-migrate.py` and this documentation

## Rules for this repository

* Every `LICENSE` file and every original copyright header must stay in place
* Files you modify should keep their original header and mention the modification
* Any distribution of UniqCore or derivative works must provide the source under GPL-3.0

See `NOTICE.md` in the repository root.
