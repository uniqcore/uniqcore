# Server events

{% hint style="info" %}
Every `UQCore:*` event is also triggered as `QBCore:*` for old scripts. See [Compatibility layer](../migration/compatibility-layer.md).
{% endhint %}

## Events you can listen to

| Event | Parameters | Description |
|---|---|---|
| `UQCore:Server:OnPlayerLoaded` | – | A character finished loading |
| `UQCore:Server:OnPlayerUpdated` | `source, key, value` | Player data changed. `key` is the changed field, or `'all'` with the full table |
| `UQCore:Server:OnJobUpdate` | `source, job` | The player's job changed |
| `UQCore:Server:OnGangUpdate` | `source, gang` | The player's gang changed |
| `UQCore:Server:OnMoneyChange` | `source, moneytype, amount, type, reason` | Money changed. `type` is `'add'`, `'remove'` or `'set'` |
| `UQCore:Server:SetDuty` | `source, onduty` | Duty state toggled |
| `UQCore:Server:PreCommandExecution` | `source, name, args, rawCommand` | Before a command runs, cancelable |
| `UQCore:Server:UpdateObject` | – | The core object was extended (`SetMethod`, `SetField`, shared data changes) |

```lua
AddEventHandler('UQCore:Server:OnJobUpdate', function(source, job)
    print(('Player %s is now %s (%s)'):format(source, job.label, job.grade.name))
end)

AddEventHandler('UQCore:Server:OnMoneyChange', function(source, moneytype, amount, changeType, reason)
    if moneytype == 'bank' and amount > 100000 then
        print(('Large bank change: %s %s'):format(changeType, amount))
    end
end)
```

## Events the core handles

Triggered by clients (or other resources) to ask the core for something:

| Event | Description |
|---|---|
| `UQCore:ToggleDuty` | Toggle the sender's duty state |
| `UQCore:UpdatePlayer` | Hunger/thirst tick and save. Rate limited to once per 10 seconds per player |
| `UQCore:CallCommand` | Run a registered command for the sender |
| `UQCore:Server:TriggerCallback` | Internal: server callback request |
| `UQCore:Server:TriggerClientCallback` | Internal: client callback response |
| `UQCore:Server:CloseServer` | Close the server and kick everyone without the whitelist permission. Requires `admin`, otherwise the sender is kicked |
| `UQCore:Server:OpenServer` | Open the server. Requires `admin`, otherwise the sender is kicked |

## Core behavior

* `playerConnecting` – checks the closed state, whitelist, bans and duplicate licenses
* `playerDropped` – saves and unloads the character
* `onResourceStop` – removes the usable items registered by the stopped resource
