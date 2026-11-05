# ESX on UniqCore (`es_extended` bridge)

`resources/[uq]/es_extended` lets ESX scripts run on uq-core. It provides the ESX API
(`ESX.GetPlayerFromId`, `xPlayer` methods, callbacks, commands, usable items, `esx:*` events, `ESX.Game`,
`ESX.UI.Menu`, ...) on top of uq-core and uq-inventory. It does not contain any ESX code; it is a translation
layer, like the QBCore and Qbox bridges.

```
ensure oxmysql
ensure uq-core
ensure es_extended      # after uq-core
ensure uq-inventory
ensure esx_menu_default # only if your ESX scripts use ESX.UI.Menu
```

## What maps to what

| ESX | UniqCore |
| --- | --- |
| `xPlayer.identifier` | citizenid |
| `money` / `bank` account | `cash` / `bank` money |
| `black_money` account | `money.black_money` (added to every character on login, no config change) |
| `job`, `job_grade` | `PlayerData.job`, grade level (`grade_name = 'boss'` for boss grades) |
| `xPlayer.getInventoryItem` / `addInventoryItem` | uq-inventory items (weight: ESX kg = uq grams / 1000) |
| loadout / `addWeapon` | weapon items in uq-inventory (`WEAPON_PISTOL` = `weapon_pistol`) |
| `group` (`user`, `mod`, `admin`, `superadmin`) | uq-core permissions (`mod`, `admin`, `god`) |
| `esx:playerLoaded`, `esx:setJob`, `esx:setAccountMoney`, `esx:onPlayerLogout`, `esx:playerDropped`, ... | fired from the matching uq-core events |

`xPlayer` objects are built from the current uq-core data on every `ESX.GetPlayerFromId`, so they are never stale.
Default `isNew` for `esx:playerLoaded` is true on a character's first login after the bridge is installed.

## Scripts that use ESX tables directly

ESX scripts that store the identifier in their own tables work when those tables contain citizenids
(`esx-db --rewrite` below). The optional `sql/esx_compat_views.sql` adds **read-only** `users` and `owned_vehicles`
views over `players` and `player_vehicles`. Scripts that write to them need a small change; `esx-scan` lists them.

## Not supported

- `ox_inventory` (use uq-inventory), `ox_lib` is not needed by the bridge.
- `ESX.CreatePickup`, `ESX.Players` (use `ESX.GetPlayerFromId` / `ESX.GetExtendedPlayers`).
- Weapon components, tints and ammo methods on `xPlayer` are accepted and ignored (handled by uq-weapons).
- `xPlayer.setMaxWeight` (the limit is the uq-inventory config, mirrored in `Config.MaxWeight` of the bridge).
- Paychecks (uq-core pays them).
- `ESX.UI.Menu` only keeps the registry; the menu itself is drawn by `esx_menu_default` / `esx_menu_dialog` /
  `esx_menu_list`, as in ESX.

## Migrating an ESX server

```bash
# 1. which resources run, which need work
python tools/uq-migrate.py esx-scan /srv/fxserver --html esx-report.html

# 2. server.cfg (dry run, add --write to apply; keeps a backup)
python tools/uq-migrate.py esx-cfg /srv/fxserver/server.cfg

# 3. jobs and items from your ESX database dump
mysqldump -u USER -p --routines DATABASE > esx-backup.sql
python tools/uq-migrate.py esx-jobs  esx-backup.sql --install resources/[uq]/uq-core
python tools/uq-migrate.py esx-items esx-backup.sql --install resources/[uq]/uq-core

# 4. characters and vehicles
python tools/uq-migrate.py esx-db esx-backup.sql --out migration --rewrite migration/esx-backup-uq.sql
mysql -u USER -p DATABASE < sql/install.sql
mysql -u USER -p DATABASE < migration/esx-to-uq.sql
```

- Run `esx-jobs` and `esx-items` first. Items and jobs that UniqCore does not have are dropped when a character
  loads (`esx-db` prints how many). `--item-map` renames ESX items to UniqCore ones (`{"bread": "sandwich"}`).
- `esx-db` converts: money / bank / black money, job + grade, name, birth date, sex, position, hunger / thirst, dead
  flag, inventory and loadout (weapons get a serial), and `owned_vehicles` (model name from the hash, properties kept
  in `mods`, `stored` -> state). It writes `esx-to-uq.sql`; the old tables are not touched and the script can be run
  again (`INSERT IGNORE` / `NOT EXISTS`).
- Citizenids are generated from the old identifier, so running it twice gives the same ids. `uq_esx_map` keeps the old
  identifier -> citizenid pairs and each character stores it in `metadata.esx_identifier`.
- `--rewrite` writes a copy of the dump where identifiers in `billing`, `user_licenses`, `addon_account_data`,
  `addon_inventory_items`, `datastore_data`, `owned_properties` are replaced by citizenids (more tables with
  `--rewrite-tables`). Import that copy for those tables.
- UniqCore logs players in with their Rockstar license. ESX servers using `steam:` identifiers have to map them
  first; `esx-db` warns when it finds any.
- Always take a backup first and test on a copy of the database.

## Tests

```bash
pip install lupa
python tools/test-esx-bridge.py     # bridge against a mocked uq-core / uq-inventory
python tools/test-esx-migrate.py    # migration tools on a small synthetic ESX dump
```
