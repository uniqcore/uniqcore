# Server functions

All functions below are in `UQCore.Functions` and are also available as exports of `uq-core` (`exports['uq-core']:GetPlayer(source)`).

```lua
local UQCore = exports['uq-core']:GetCoreObject()
```

## Players

| Function | Returns | Description |
|---|---|---|
| `GetPlayer(source)` | Player or `nil` | Player object by server id. A license/identifier string also works |
| `GetPlayerByCitizenId(citizenid)` | Player or `nil` | Online player by citizen id |
| `GetOfflinePlayerByCitizenId(citizenid)` | Player or `nil` | Loads a character from the database without a connected player |
| `GetPlayerByLicense(license)` | Player or `nil` | Player by Rockstar license |
| `GetPlayerByPhone(number)` | Player or `nil` | Player by phone number |
| `GetPlayerByAccount(account)` | Player or `nil` | Player by bank account number |
| `GetPlayerByCharInfo(property, value)` | Player or `nil` | Player whose `charinfo[property]` equals `value` |
| `GetPlayers()` | table | List of all connected server ids |
| `GetUQPlayers()` | table | All loaded Player objects, keyed by server id. `GetQBPlayers` is kept as a legacy alias |
| `GetSource(identifier)` | number | Server id for an identifier, `0` if not found |
| `GetIdentifier(source, idtype)` | string or `nil` | Identifier of a type, defaults to `license` |
| `GetCoords(entity)` | `vector4` | Coordinates and heading of an entity |

```lua
local Player = UQCore.Functions.GetPlayer(source)
if Player then
    print(Player.PlayerData.charinfo.firstname)
end
```

## Jobs and duty

| Function | Returns | Description |
|---|---|---|
| `GetPlayersByJob(job, checkOnDuty)` | `table, count` | Sources with that job name **or job type**. Pass `true` to count only players on duty |
| `GetPlayersOnDuty(job)` | `table, count` | Same as above, on duty only |
| `GetDutyCount(job)` | number | Number of players on duty for a job |

```lua
local cops, count = UQCore.Functions.GetPlayersByJob('police', true)
```

## Closest entities

| Function | Description |
|---|---|
| `GetClosestPlayer(source, coords)` | Closest other player |
| `GetClosestPed(source, coords)` | Closest ped |
| `GetClosestVehicle(source, coords)` | Closest vehicle |
| `GetClosestObject(source, coords)` | Closest object |

## Routing buckets

| Function | Description |
|---|---|
| `SetPlayerBucket(source, bucket)` | Move a player to a routing bucket |
| `SetEntityBucket(entity, bucket)` | Move an entity to a routing bucket |
| `GetPlayersInBucket(bucket)` | Players in a bucket |
| `GetEntitiesInBucket(bucket)` | Entities in a bucket |
| `GetBucketObjects()` | The tables that track player and entity buckets |

## Vehicles

| Function | Description |
|---|---|
| `SpawnVehicle(source, model, coords, warp)` | Spawn a vehicle server side. `model` can be a name or a hash. `coords` defaults to the player position, `warp` puts the player in the driver seat |
| `CreateAutomobile(source, model, coords, warp)` | Same, using an automobile entity |
| `CreateVehicle(source, model, vehtype, coords, warp)` | Same, with an explicit vehicle type |

## Items

| Function | Description |
|---|---|
| `CreateUseableItem(item, cb)` | Register a usable item, see [Usable items](usable-items.md) |
| `CanUseItem(item)` | Returns the usable-item entry or `nil` |
| `HasItem(source, items, amount)` | Checks whether the player has the item(s) |

## Permissions and access

| Function | Description |
|---|---|
| `AddPermission(source, permission)` | Add a permission group |
| `RemovePermission(source, permission)` | Remove a permission group |
| `HasPermission(source, permission)` | Check a permission |
| `GetPermission(source)` | Returns a table of the configured groups the player has, for example `{ admin = true }` |
| `IsWhitelisted(source)` | Check the whitelist |
| `IsPlayerBanned(source)` | Returns `true, message` if the player is banned, otherwise `false` |
| `IsLicenseInUse(license)` | Check for a duplicate connection |
| `Kick(source, reason, setKickReason, deferrals)` | Kick a player; the server Discord link is appended to the reason |
| `IsOptin(source)` / `ToggleOptin(source)` | Read or toggle the opt-in state |

See [Permissions](../core/permissions.md).

## Notifications

```lua
UQCore.Functions.Notify(source, 'Saved!', 'success', 5000)
```

Types: `success`, `primary`, `warning`, `error`, `police`, `ambulance`. `text` may also be a table: `{ text = 'Title', caption = 'Details' }`.

## Generators

| Function | Description |
|---|---|
| `CreatePhoneNumber()` | Generate a phone number |
| `CreateAccountNumber()` | Generate a bank account number |

## Misc

| Function | Description |
|---|---|
| `GetDatabaseInfo()` | Information about the connected database |
| `AddPlayerMethod(ids, methodName, handler)` | Add a method to online Player objects |
| `AddPlayerField(ids, fieldName, data)` | Add a field to online Player objects |
| `TriggerClientCallback(name, source, ...)` | Call a client callback, see [Callbacks](callbacks.md) |
| `CreateCallback(name, cb)` | Register a server callback, see [Callbacks](callbacks.md) |

## Shared helpers

Available on both sides as `UQCore.Shared`:

| Function | Description |
|---|---|
| `RandomStr(length)` / `RandomInt(length)` | Random string / number string |
| `SplitStr(str, delimiter)` | Split a string |
| `Trim(value)` | Trim whitespace |
| `FirstToUpper(value)` | Capitalize the first letter |
| `Round(value, numDecimalPlaces)` | Round a number |
| `IsFunction(value)` | `true` for functions and function references |
| `ChangeVehicleExtra(vehicle, extra, enable)` | Toggle a vehicle extra |
| `SetDefaultVehicleExtras(vehicle, config)` | Apply a set of extras |
