# Shared data (items, jobs, gangs, vehicles)

Static game data lives in `uq-core/shared/` and is available on both sides as `UQCore.Shared`.

| File | Table |
|---|---|
| `shared/items.lua` | `UQCore.Shared.Items` |
| `shared/jobs.lua` | `UQCore.Shared.Jobs` |
| `shared/gangs.lua` | `UQCore.Shared.Gangs` |
| `shared/vehicles.lua` | `UQCore.Shared.Vehicles` |
| `shared/weapons.lua` | `UQCore.Shared.Weapons` |
| `shared/locations.lua` | `UQCore.Shared.Locations` |

You can read any of them from another resource with the `GetShared` export:

```lua
local items = exports['uq-core']:GetShared('Items')
local bread = exports['uq-core']:GetShared('Items', 'bread')
```

Valid namespaces: `Vehicles`, `VehicleHashes`, `Items`, `Gangs`, `Jobs`, `Locations`, `Weapons`, `StarterItems`.

## Items

```lua
UQCore.Shared.Items = {
    weapon_knife = {
        name = 'weapon_knife',
        label = 'Knife',
        weight = 1000,
        type = 'weapon',
        ammotype = nil,
        image = 'weapon_knife.png',
        unique = true,
        useable = false,
        description = 'An instrument composed of a blade fixed into a handle'
    },
}
```

| Field | Description |
|---|---|
| `name` | Item name, must match the table key |
| `label` | Display name |
| `weight` | Weight in grams |
| `type` | `item` or `weapon` |
| `image` | File name of the inventory image |
| `unique` | `true` if every copy is stored separately with its own info |
| `useable` | `true` if the item can be used |
| `description` | Text shown in the inventory |

You can also add items at runtime without editing the file, see [Core exports](exports.md).

## Jobs

```lua
UQCore.Shared.Jobs = {
    police = {
        label = 'Law Enforcement',
        type = 'leo',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Recruit', payment = 50 },
            ['1'] = { name = 'Officer', payment = 75 },
            ['4'] = { name = 'Chief', isboss = true, payment = 150 },
        },
    },
}
```

| Field | Description |
|---|---|
| `label` | Display name |
| `type` | Optional job type (for example `leo`, `ems`). Functions such as `GetPlayersByJob` match both the name and the type |
| `defaultDuty` | Duty state at login |
| `offDutyPay` | Pay the salary while off duty |
| `grades` | Table keyed by grade level (as a string). Each grade has `name`, `payment` and optional `isboss` |

`UQCore.Shared.ForceJobDefaultDutyAtLogin = true` forces the duty state to `defaultDuty` at login. Set it to `false` to restore the last saved duty state.

## Gangs

```lua
UQCore.Shared.Gangs = {
    ballas = {
        label = 'Ballas',
        grades = {
            ['0'] = { name = 'Recruit' },
            ['3'] = { name = 'Boss', isboss = true },
        },
    },
}
```

`none` is the default gang and must always exist.

## Vehicles

```lua
{
    model = 'asbo',        -- spawn code
    name = 'Asbo',         -- display name
    brand = 'Maxwell',
    price = 4000,
    category = 'compacts', -- follows GetVehicleClass() categories
    type = 'automobile',   -- vehicle type used for spawning
    shop = 'pdm',          -- one shop, or a list: { 'pdm', 'luxury' }
}
```

## Locations

`UQCore.Shared.Locations` is a table of named `vector4` coordinates, mostly interior (MLO) entrances, used by apartments, houses and spawn. Add your own entries and reference them by key.
