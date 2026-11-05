# Migrating from QBCore

## Migration toolkit

`tools/uq-migrate.py` (Python 3, no extra packages) does the migration in four steps. Nothing is
changed unless you pass `--write` / `--rewrite`, and every write keeps a backup.

```bash
# 1. Scan your server: what runs as-is, what must be replaced, what is broken
python tools/uq-migrate.py scan /path/to/server --html report.html

# 2. Rewrite server.cfg (qb-core -> uq-core, [qb] -> [uq]); preview first, then --write
python tools/uq-migrate.py cfg /path/to/server.cfg --add-qbx
python tools/uq-migrate.py cfg /path/to/server.cfg --add-qbx --write

# 3. Database: back up first, then compare the dump with the UniqCore schema
mysqldump -u USER -p --routines DATABASE > before-uniqcore.sql
python tools/uq-migrate.py db before-uniqcore.sql --out migration/
mysql -u USER -p DATABASE < migration/uq-schema-migration.sql

# 4. Optional: convert single scripts to native UniqCore naming
python tools/uq-migrate.py convert /path/to/resources --only my-script --dry-run
```

### scan

Every resource gets one status:

| Status | Meaning |
|---|---|
| `ok` | Runs through the compatibility layer, no findings |
| `replace` | Official `qb-*` resource that UniqCore already ships as `uq-*`. Remove the old one |
| `attention` | Should run, but has a finding you should check |
| `broken` | Uses something UniqCore does not provide (for example `exports['qb-crypto']`) |

Findings: `MISSING_QB_DEP`, `TRIGGERS_CORE_EVENT` (script triggers a core event under the `QBCore:` name, see Known limits), `NUI_URL`, `OX_INVENTORY` (not bridged), `QBX_EXPORT_MISSING` (Qbox script calls an
`exports.qbx_core` function the bridge does not have). The exit code is 1 when something is `broken`, so it can be
used in CI.

### db

* Adds missing tables and columns from `sql/install.sql`. Nothing is dropped or changed. The script is safe to
  run more than once. Indexes and foreign keys are not generated.
* Your own tables are never touched.
* Reports old `qb-*` resource names stored in your data, with a sample. `--rewrite NEW.sql` writes a rewritten copy
  of the dump (exact resource names only, UniqCore tables only). Custom tables are skipped on purpose because free
  text could be damaged; add one with `--rewrite-tables TABLE` if you checked it.
* Old `qb-inventory` tables (`stashitems`, `gloveboxitems`, `trunkitems`) are detected. Move them with
  `sql/resources/uq-inventory__migrate.sql` after the schema migration.

Check the result on a copy of your database before you use it on the live one.

## Running QBCore scripts unchanged (compatibility layer)

| Mechanism | What it does |
|---|---|
| `provide 'qb-*'` in every `uq-*` manifest | `exports['qb-core']`, `exports['qb-inventory']`, `dependency 'qb-target'` etc. resolve to the UniqCore resource |
| Legacy event bridge (`uq-core/shared/compat.lua`) | Every `UQCore:*` event emitted by the core is also emitted as `QBCore:*`, so scripts that listen to `QBCore:Client:OnPlayerLoaded`, `QBCore:Client:OnJobUpdate`, ... work. Events that old scripts send *into* the core (`QBCore:Notify`, `QBCore:CallCommand`, `QBCore:ToggleDuty`, callbacks, ...) are also accepted under the `QBCore:` name |
| `GetQBPlayers` alias | Old function name still works |
| `qbadmin.join` ace | Still accepted next to `uqadmin.join` |

Typical third-party scripts (`local QBCore = exports['qb-core']:GetCoreObject()`) run without edits.

### Known limits

- The bridge covers events emitted by `uq-core`, `uq-multicharacter` and `uq-spawn`. Events emitted by other `uq-*` resources only exist under the `UQCore:` name.
- These events are emitted by the core and are only **mirrored** (old scripts can listen to them under the `QBCore:` name, the core handler stays under `UQCore:`): `Client:OnPlayerLoaded`, `Client:OnPlayerUnload`, `Client:OnPlayerUpdated`, `Client:OnSharedUpdate`, `Client:OnSharedUpdateMultiple`, `Client:PvpHasToggled`, `Client:VehicleInfo`, `Server:OnPlayerUpdated`. A script that *triggers* one of them under the `QBCore:` name does not reach the core handler.
- Third-party multicharacter / spawn scripts trigger `QBCore:Server:OnPlayerLoaded`, which the core does not accept under that name. Use `uq-multicharacter` / `uq-spawn`, or convert the script. `uq-migrate.py scan` reports this as `TRIGGERS_CORE_EVENT`.
- Scripts that hard-code NUI URLs like `https://qb-inventory/...` need converting.
- Not yet verified in-game against a large set of third-party scripts - report problems as issues. The event bridge is covered by `tools/test-compat.py`.

## Running Qbox scripts

Qbox (`qbx_core`) scripts are supported through the `qbx_core` bridge resource. See [QBOX.md](QBOX.md).

ESX servers: the `es_extended` bridge runs ESX scripts, and `uq-migrate.py esx-scan / esx-cfg / esx-jobs / esx-items / esx-db`
move the server and the database. See [ESX.md](ESX.md).

## Converting a script to native UniqCore

```bash
python tools/uq-convert.py path/to/script --dry-run   # preview
python tools/uq-convert.py path/to/script --backup    # convert, keep a .bak copy
```

The tool renames `qb-` to `uq-`, `QBCore` to `UQCore`, `QBCore:` events, and `[qb]` folders.
LICENSE files are never touched.
