# Qbox (qbx_core) support

UniqCore can run **Qbox scripts** next to QBCore scripts. The bridge is the resource
`resources/[uq]/qbx_core`. It must be called `qbx_core`, because Qbox scripts use
`exports.qbx_core:...`, `dependency 'qbx_core'` and file paths like `@qbx_core/modules/lib.lua`.
It does not replace `uq-core`; it only translates the Qbox API into `uq-core` calls.

```
 QBCore script ──exports['qb-core']────────────────┐
                                                   ├──► uq-core  (players, jobs, money, database)
 Qbox script ───exports.qbx_core──► qbx_core ──────┘
                                    (bridge)
```

## Install

1. Install `ox_lib` (required by the bridge and by every Qbox script) and `oxmysql`.
2. `qbx_core` is already inside `resources/[uq]`. Start it **after** `uq-core`:

```
ensure oxmysql
ensure ox_lib
ensure uq-core
ensure qbx_core
ensure [uq]
```

3. Do **not** run the real Qbox `qbx_core` on the same server. Only one resource may use that name.

## What is supported

### Exports (server)

| Area | Exports |
|---|---|
| Players | `GetPlayer` (source or identifier), `GetPlayerByCitizenId`, `GetPlayerByPhone`, `GetOfflinePlayer`, `GetSource`, `GetQBPlayers`, `GetPlayersData`, `SearchPlayers` |
| Login | `Login`, `Logout`, `CreatePlayer`, `Save`, `SaveOffline`, `DeleteCharacter`, `GenerateUniqueIdentifier` |
| Data | `SetPlayerData`, `UpdatePlayerData`, `SetMetadata` / `GetMetadata` (also `'a.b'` paths), `SetCharInfo` |
| Money | `AddMoney`, `RemoveMoney`, `SetMoney`, `GetMoney` - online and offline (by citizenid) |
| Groups | `SetJob`, `SetGang`, `SetJobDuty`, `AddPlayerToJob/Gang`, `RemovePlayerFromJob/Gang`, `SetPlayerPrimaryJob/Gang`, `HasGroup`, `HasPrimaryGroup`, `GetGroups`, `GetGroupMembers`, `IsGradeBoss` |
| Shared data | `GetJobs`, `GetGangs`, `GetJob`, `GetGang`, `CreateJob(s)`, `RemoveJob`, `CreateGangs`, `RemoveGang`, `Upsert*Data`, `Upsert*Grade`, `Remove*Grade`, `GetVehiclesByName/Hash/Category`, `GetWeapons`, `GetLocations` |
| Misc | `Notify`, `CreateUseableItem`, `CanUseItem`, permissions (`AddPermission`, `HasPermission`, ...), `IsWhitelisted`, `IsPlayerBanned`, `ExploitBan`, `GetCoreVersion`, buckets, `GetDutyCountJob/Type`, `DeleteVehicle` |

### Exports (client)

`GetPlayerData`, `HasGroup`, `HasPrimaryGroup`, `GetGroups`, `GetJobs`, `GetGangs`, `GetJob`, `GetGang`,
`Notify`, `GetVehiclesByName/Hash/Category`, `GetWeapons`, `GetLocations`.

### Events

Sent by the bridge, with the Qbox names and arguments:

| Event | Side | When |
|---|---|---|
| `qbx_core:server:onGroupUpdate` / `qbx_core:client:onGroupUpdate` | both | primary job/gang changed, or a group was added / removed |
| `qbx_core:server:onSetMetaData` / `qbx_core:client:onSetMetaData` | both | a metadata value changed |
| `qbx_core:server:playerLoggedOut` / `qbx_core:client:playerLoggedOut` | both | character unloaded |
| `qbx_core:server:characterDeleted` | server | `DeleteCharacter` |

The `QBCore:*` events that Qbox scripts also use (`QBCore:Client:OnPlayerLoaded`, `QBCore:Server:OnJobUpdate`,
`QBCore:Player:SetPlayerData`, `QBCore:Server:OnMoneyChange`, ...) already come from the `uq-core` legacy event bridge.

### Modules

`@qbx_core/modules/lib.lua` (the `qbx` helper table), `@qbx_core/modules/playerdata.lua` (`QBX.PlayerData`) and
`@qbx_core/modules/utils.lua` are included, so manifests like
`shared_scripts { '@ox_lib/init.lua', '@qbx_core/modules/lib.lua' }` work unchanged.

### Player object

`GetPlayer` returns a normal `uq-core` player with the Qbox additions:
`PlayerData.jobs`, `PlayerData.gangs`, `job.payment`, `job.bankAuth`, `gang.bankAuth`, and
`Functions.SetJob` / `Functions.SetGang` that return `(success, errorResult)` and accept integer grades.

## Multiple jobs and gangs

`uq-core` stores one job and one gang per player (like QBCore). Qbox lets a player hold several.
The bridge emulates that: extra groups are stored in the character metadata key `uq_groups`
and `HasGroup`, `GetGroups`, `PlayerData.jobs` and `PlayerData.gangs` read them. Nothing changes in the
database schema. Every primary job / gang counts as a member automatically.

## Known limits (please read)

- **Not tested in a live server yet.** The bridge was checked with a syntax check and a scripted test against a mocked
  `uq-core` (48 checks, `tools/test-qbx-bridge.py`). Test on a staging server first and report problems as issues.
- **Inventory:** Qbox scripts that call `exports.ox_inventory` need `ox_inventory` itself. `uq-inventory` is a
  `qb-inventory` fork and is not an `ox_inventory` replacement. Scripts that use `Player.Functions.AddItem` etc. work.
- `GetGroupMembers` and `SearchPlayers` only look at the primary job/gang and the `players` table.
- `EnablePersistence` / `DisablePersistence` are no-ops (no vehicle persistence in `uq-core`).
- `GetUserId` / `GetPlayerByUserId` return `nil` (UniqCore has no user ids).
- The `player_groups` table of Qbox is not used; existing Qbox data is not migrated automatically.
- Qbox-only server features are not part of the bridge: queue, character UI, `lib.callback` handlers like
  `qbx_core:server:getCharacters`. Use `uq-multicharacter` / `uq-spawn`.
- Qbox `config/*.lua` and `convar`s (`qbx:*`) are not read.

## Licensing

`modules/lib.lua`, `modules/playerdata.lua` and `modules/utils.lua` are copied from
[Qbox-project/qbx_core](https://github.com/Qbox-project/qbx_core) (GPL-3.0, see `qbx_core/LICENSE`).
`HasPlayerGotGroup` in `shared/groups.lua` follows the ox_target implementation (MIT).
The rest of the bridge is GPL-3.0 as well, like the rest of UniqCore.
