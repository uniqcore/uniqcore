# Migrating from QBCore

## Existing server data

Database table names (`players`, `player_vehicles`, ...) are unchanged, so player data keeps working.
Check for stored values that contain the old prefix and update them if needed:

```sql
SELECT TABLE_NAME, COLUMN_NAME FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND DATA_TYPE IN ('varchar','text','longtext','json');
-- then, per column that contains old values (back up first):
UPDATE some_table SET some_column = REPLACE(some_column, 'qb-', 'uq-') WHERE some_column LIKE '%qb-%';
```

Replace `ensure qb-core` / `ensure [qb]` in `server.cfg` with `ensure uq-core` / `ensure [uq]`.

## Running QBCore scripts unchanged (compatibility layer)

| Mechanism | What it does |
|---|---|
| `provide 'qb-*'` in every `uq-*` manifest | `exports['qb-core']`, `exports['qb-inventory']`, `dependency 'qb-target'` etc. resolve to the UniqCore resource |
| Legacy event bridge (`uq-core/shared/compat.lua`) | `UQCore:*` events emitted by the core are also emitted as `QBCore:*`; core-handled events also accept the `QBCore:*` name |
| `GetQBPlayers` alias | Old function name still works |
| `qbadmin.join` ace | Still accepted next to `uqadmin.join` |

Typical third-party scripts (`local QBCore = exports['qb-core']:GetCoreObject()`) run without edits.

### Known limits

- The bridge covers events emitted by `uq-core`, `uq-multicharacter` and `uq-spawn`. Events emitted by other `uq-*` resources only exist under the `UQCore:` name.
- Core-handled events are not mirrored on emit (this prevents handlers from running twice), so a third-party script cannot *listen* to those under the `QBCore:` name. Trigger them as usual instead.
- Scripts that hard-code NUI URLs like `https://qb-inventory/...` need converting.
- Not yet verified in-game against a large set of third-party scripts - report problems as issues.

## Running Qbox scripts

Qbox (`qbx_core`) scripts are supported through the `qbx_core` bridge resource. See [QBOX.md](QBOX.md).

## Converting a script to native UniqCore

```bash
python tools/uq-convert.py path/to/script --dry-run   # preview
python tools/uq-convert.py path/to/script --backup    # convert, keep a .bak copy
```

The tool renames `qb-` to `uq-`, `QBCore` to `UQCore`, `QBCore:` events, and `[qb]` folders.
LICENSE files are never touched.
