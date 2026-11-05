# uq-target

Targeting system for interacting with predefined entities, models, entity types and zones. It `provide`s `qb-target` and is based on qtarget and bt-target.

## Dependencies

* `PolyZone`
* `uq-core` (optional, needed for job, gang, citizenid and item checks)

## Basics

{% hint style="warning" %}
All exports must be called on the **client**.
{% endhint %}

### Zones

```lua
exports['uq-target']:AddBoxZone('MissionRowDutyClipboard', vector3(441.7989, -982.0529, 30.67834), 0.45, 0.35, {
    name = 'MissionRowDutyClipboard',
    heading = 11.0,
    debugPoly = false,
    minZ = 30.77834,
    maxZ = 30.87834,
}, {
    options = {
        {
            type = 'client',
            event = 'uq-policejob:ToggleDuty',
            icon = 'fas fa-sign-in-alt',
            label = 'Sign In',
            job = 'police',
        },
    },
    distance = 2.5
})
```

### Option fields

| Field | Description |
|---|---|
| `type` | Optional. How `event` is triggered: `client`, `server`, `command` or `uqcommand` |
| `event` | The event (or command) to trigger |
| `icon` | Font Awesome class |
| `label` | Text shown to the player |
| `job` / `gang` / `citizenid` / `item` | Only show the option to players matching the requirement |
| `excludejob` / `excludegang` | Hide the option from a job or gang |
| `canInteract` | `function(entity, distance, data)` for advanced checks |

## Exports

| Group | Exports |
|---|---|
| Zones | `AddCircleZone`, `AddBoxZone`, `AddPolyZone`, `AddComboZone`, `AddEntityZone` |
| Models and entities | `AddTargetModel`, `AddTargetEntity`, `AddTargetBone` |
| Global targets | `AddGlobalPlayer`, `AddGlobalPed`, `AddGlobalVehicle`, `AddGlobalObject`, `AddGlobalType` |
| Reading data | `GetTargetModelData`, `GetTargetEntityData`, `GetTargetBoneData`, `GetGlobalPlayerData`, `GetGlobalPedData`, `GetGlobalVehicleData`, `GetGlobalObjectData`, `GetGlobalTypeData` |
| Control | `AllowTargeting`, `DisableTarget`, `EnableNUI`, `DisableNUI`, `CheckEntity`, `CheckBones`, `DrawOutlineEntity` |
| Peds | `SpawnPed`, `RemoveSpawnedPed`, `GetPeds`, `DeletePeds`, `UpdatePedsData` |

More examples and templates are in the resource folder: `EXAMPLES.md` and `TEMPLATES.md`.
