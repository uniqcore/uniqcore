# Client functions

```lua
local UQCore = exports['uq-core']:GetCoreObject()
```

## Player

| Function | Description |
|---|---|
| `GetPlayerData(cb?)` | Returns `UQCore.PlayerData`, or passes it to `cb`. See [Player data](../core/player-data.md) |
| `GetName()` | Character full name |
| `GetCoords(entity)` | `vector4` with heading |
| `HasItem(items, amount)` | Checks the inventory through `uq-inventory` |
| `IsWearingGloves()` | `true` if the ped wears gloves |

```lua
local PlayerData = UQCore.Functions.GetPlayerData()
if PlayerData.job.name == 'police' and PlayerData.job.onduty then
    -- ...
end
```

## Notifications and progress

```lua
UQCore.Functions.Notify('Saved', 'success', 5000)
UQCore.Functions.Notify({ text = 'Title', caption = 'Details' }, 'primary')
```

`Notify(text, type, length, icon)` – types: `success`, `primary`, `warning`, `error`, `police`, `ambulance`.

```lua
UQCore.Functions.Progressbar('repair', 'Repairing...', 5000, false, true, {
    disableMovement = true,
    disableCarMovement = true,
    disableMouse = false,
    disableCombat = true,
}, {}, {}, {}, function()
    -- finished
end, function()
    -- cancelled
end)
```

`Progressbar(name, label, duration, useWhileDead, canCancel, disableControls, animation, prop, propTwo, onFinish, onCancel)` requires the `uq-progressbar` resource (shipped with UniqCore) to be started.

## Callbacks

| Function | Description |
|---|---|
| `TriggerCallback(name, cb?, ...)` | Ask the server. Without `cb` it waits and returns the result |
| `CreateClientCallback(name, handler)` | Register a callback the server can call |

See [Callbacks](../server/callbacks.md).

## Entities

| Function | Description |
|---|---|
| `GetVehicles()`, `GetObjects()`, `GetPlayers()` | Pools of entities |
| `GetPeds(ignoreList)` | Pool of peds |
| `GetPlayersFromCoords(coords, distance)` | Players within a distance |
| `GetClosestPlayer(coords)` | `player, distance` (`-1, -1` if nobody is found) |
| `GetClosestPed(coords, ignoreList)` | `ped, distance` |
| `GetClosestVehicle(coords)` | `vehicle, distance` |
| `GetClosestObject(coords)` | `object, distance` |
| `GetClosestBone(entity, list)` / `GetBoneDistance(entity, boneType, boneIndex)` | Bone helpers |
| `AttachProp(ped, model, boneId, x, y, z, xR, yR, zR, vertex)` | Attach a prop to a ped |
| `LookAtEntity(entity, timeout, speed)` | Turn the player to an entity |
| `SpawnClear(coords, radius)` | `true` if no vehicle blocks the spot |

## Vehicles

| Function | Description |
|---|---|
| `SpawnVehicle(model, cb, coords, isnetworked, teleportInto)` | Spawn a vehicle, `cb(vehicle)` runs when ready |
| `DeleteVehicle(vehicle)` | Delete a vehicle |
| `GetPlate(vehicle)` | Plate text |
| `GetVehicleLabel(vehicle)` | Display name |
| `GetVehicleProperties(vehicle)` | Table with all mods, colors and extras |
| `SetVehicleProperties(vehicle, props)` | Apply a properties table |

```lua
UQCore.Functions.SpawnVehicle('adder', function(veh)
    SetVehicleNumberPlateText(veh, 'UNIQ' .. math.random(100, 999))
end, vector4(-1035.7, -2731.8, 12.8, 0.0), true, true)
```

## Loading

| Function | Description |
|---|---|
| `LoadModel(model, timeout)` | Request a model and wait |
| `RequestAnimDict(animDict, timeout)` | Request an animation dictionary |
| `LoadAnimSet(animSet, timeout)` | Request an animation set |
| `LoadParticleDictionary(dictionary, timeout)` | Request a particle dictionary |
| `PlayAnim(animDict, animName, upperbodyOnly, duration)` | Play an animation |

## Particles

`StartParticleAtCoord(dict, ptName, looped, coords, rot, scale, alpha, color, duration)` and `StartParticleOnEntity(dict, ptName, looped, entity, bone, offset, rot, scale, alpha, color, evolution, duration)`.

## World information

| Function | Description |
|---|---|
| `GetStreetNametAtCoords(coords)` | Returns `{ main = '...', cross = '...' }` |
| `GetZoneAtCoords(coords)` | Zone label |
| `GetCardinalDirection(entity)` | `'North'`, `'East'`, `'South'` or `'West'` (defaults to the player ped) |
| `GetCurrentTime()` | Table with the in-game time (`hour`, `min`, `ampm`) |
| `GetGroundZCoord(coords)` | Ground Z at coordinates |
| `GetGroundHash(entity)` | Surface material under an entity |
| `DrawText(x, y, width, height, scale, r, g, b, a, text)` | Draw 2D text for one frame |

## Debug

`UQCore.Debug(resource, obj, depth)` prints a table.
