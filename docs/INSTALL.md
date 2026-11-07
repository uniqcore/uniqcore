# UniqCore installation guide

## Quick install with txAdmin

In txAdmin choose **Deploy**, then **Custom Template / Recipe URL**, and use the raw URL of
[`txAdminRecipe/uniqcore.yaml`](../txAdminRecipe/uniqcore.yaml). The recipe downloads UniqCore, the
required libraries and `pma-voice`, imports `sql/install.sql` and writes a ready `server.cfg`.
The repository must be public for txAdmin to download it. The manual steps below are for servers
without txAdmin.

## 1. Prerequisites

| Requirement | Notes |
|---|---|
| FXServer | Recent recommended artifact; `set onesync on` |
| Database | MariaDB 10.5+ or MySQL 8+ |
| Libraries | `oxmysql`, `PolyZone`, `menuv` (the progress bar ships as `uq-progressbar`) |
| Optional | `pma-voice` (voice), `screenshot-basic` (admin screenshots), `ox_lib` (needed for the Qbox bridge, see [QBOX.md](QBOX.md)) |

Install the libraries from their official repositories and place them in your `resources` folder.

## 2. Get UniqCore

```bash
git clone https://github.com/uniqcore/uniqcore.git
```

Copy `resources/[uq]` into your server's `resources` folder. Keep the brackets in the folder name.

## 3. Database

1. Create an empty database (utf8mb4), for example `uniqcore`
2. Import `sql/install.sql` (safe to run more than once; it only creates missing tables)

```bash
mysql -u USER -p uniqcore < sql/install.sql
```

3. Set the connection string for oxmysql in `server.cfg`:

```
set mysql_connection_string "mysql://user:password@localhost/uniqcore?charset=utf8mb4"
```

## 4. server.cfg

Use `server.cfg.example` as a base. The order is: libraries -> `uq-core` -> `uq-loading` / `uq-multicharacter` / `uq-spawn` -> `[uq]`.

Give yourself admin rights by adding your license identifier:

```
add_principal identifier.license:YOUR_LICENSE group.admin
```

## 5. First start

1. Start the server and watch the console. `uq-core` must start without errors.
2. Join, create a character, and spawn.
3. Test the basics: inventory, HUD, phone, a job menu, and one vehicle shop purchase.

## 6. Configuration

- Core settings: `resources/[uq]/uq-core/config.lua` (server name, money, permissions, default spawn)
- Items, jobs, gangs, vehicles: `resources/[uq]/uq-core/shared/*.lua`
- Language: `sets locale "en-US"` and the `locale/` folder of each resource (English is the default)

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| `Could not find dependency uq-core` | Check `ensure uq-core` comes before other `uq-*` resources |
| Database errors on start | Verify the connection string and that `sql/install.sql` was imported |
| A script says `qb-core` not found | Make sure `uq-core` is started; it provides `qb-core` to legacy scripts |
| Nothing happens with a third-party script | See [MIGRATION.md](MIGRATION.md) |
| Cannot join (server closed) | Add `add_ace group.admin uqadmin.join allow` |

## 8. Updating

Pull the latest repository, replace `resources/[uq]`, re-import `sql/install.sql`, and read the
[CHANGELOG](../CHANGELOG.md) for breaking changes. Always back up your database first.
