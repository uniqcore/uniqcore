# Client events

| Event | Parameters | Description |
|---|---|---|
| `UQCore:Client:OnPlayerLoaded` | – | The character is loaded. `UQCore.PlayerData` is ready |
| `UQCore:Client:OnPlayerUnload` | – | The character logged out |
| `UQCore:Client:OnPlayerUpdated` | `key, value` | Player data changed. `key` can be `'all'` |
| `UQCore:Client:OnJobUpdate` | `job` | The job changed |
| `UQCore:Client:OnGangUpdate` | `gang` | The gang changed |
| `UQCore:Client:OnMoneyChange` | `moneytype, amount, type, reason` | Money changed. `type` is `'add'`, `'remove'` or `'set'` |
| `UQCore:Client:SetDuty` | `onduty` | Duty state changed |
| `UQCore:Client:PvpHasToggled` | `state` | PvP was toggled |
| `UQCore:Client:OnSharedUpdate` | `tableName, key, value` | One shared entry changed (for example a new job) |
| `UQCore:Client:OnSharedUpdateMultiple` | `tableName, values` | Several shared entries changed |
| `UQCore:Notify` | `text, type, length, icon` | Show a notification |

```lua
RegisterNetEvent('UQCore:Client:OnPlayerLoaded', function()
    local PlayerData = UQCore.Functions.GetPlayerData()
    print('Welcome ' .. PlayerData.charinfo.firstname)
end)

RegisterNetEvent('UQCore:Client:OnJobUpdate', function(job)
    print('New job: ' .. job.label)
end)
```

## Command events

Used by the built-in admin commands: `UQCore:Command:TeleportToPlayer`, `UQCore:Command:TeleportToCoords`, `UQCore:Command:GoToMarker`, `UQCore:Command:SpawnVehicle`, `UQCore:Command:DeleteVehicle`, `UQCore:Command:ShowMe3D`.
