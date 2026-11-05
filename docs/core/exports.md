# Core exports

All exports are called with `exports['uq-core']:Name(...)`.

## Core object

| Export | Description |
|---|---|
| `GetCoreObject(filters?)` | Returns the core object, or only the requested tables. See [Overview](../getting-started/overview.md#getting-the-core-object) |
| `GetShared(namespace, item?)` | Returns a shared table or a single entry. See [Shared data](shared-data.md) |
| `GetCoreVersion()` | Returns the version from the `uq-core` manifest |

## Extending the core

| Export | Description |
|---|---|
| `SetMethod(name, handler)` | Adds a function to `UQCore.Functions`. Returns `false, 'method_exists'` if the name is taken |
| `SetField(name, data)` | Adds a field to the `UQCore` table. Returns `false, 'field_exists'` if the name is taken |

Both return `true, 'success'` on success and fire `UQCore:Server:UpdateObject`.

## Runtime items, jobs and gangs

These change the shared tables on the server and push the change to every client.

| Export | Description |
|---|---|
| `AddItem(name, item)` / `AddItems(items)` | Add one or many items |
| `UpdateItem(name, item)` | Replace an existing item |
| `RemoveItem(name)` | Remove an item |
| `AddJob(name, job)` / `AddJobs(jobs)` | Add one or many jobs |
| `UpdateJob(name, job)` | Replace an existing job |
| `RemoveJob(name)` | Remove a job |
| `AddGang(name, gang)` / `AddGangs(gangs)` | Add one or many gangs |
| `UpdateGang(name, gang)` | Replace an existing gang |
| `RemoveGang(name)` | Remove a gang |

All of them return `success, message`. Possible messages include `invalid_job_name`, `job_exists`, `job_not_exists`, `invalid_item_name`, `item_exists`.

```lua
local ok, msg = exports['uq-core']:AddJob('mechanic2', {
    label = 'Garage',
    defaultDuty = true,
    offDutyPay = false,
    grades = { ['0'] = { name = 'Apprentice', payment = 40 } },
})
if not ok then print('AddJob failed: ' .. msg) end
```

## Security

| Export | Description |
|---|---|
| `ExploitBan(playerId, origin)` | Permanently bans the player (license, discord, ip) with `origin` as the ban reason and drops them |

## Function exports

Every function in `UQCore.Functions` on the server is also exported, so these are equivalent:

```lua
UQCore.Functions.GetPlayer(source)
exports['uq-core']:GetPlayer(source)
```
