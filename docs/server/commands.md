# Commands

## Built-in commands

| Command | Permission | Description |
|---|---|---|
| `/tp [id]`, `/tp [location]`, `/tp [x] [y] [z] [heading]` | admin | Teleport to a player, to a named entry of `UQCore.Shared.Locations`, or to coordinates |
| `/tpm` | admin | Teleport to the waypoint marker |
| `/togglepvp` | admin | Toggle PvP |
| `/addpermission [id] [permission]` | god | Give a player a permission group |
| `/removepermission [id] [permission]` | god | Remove a permission group |
| `/openserver` | admin | Open the server |
| `/closeserver [reason]` | admin | Close the server to everyone without `uqadmin.join` |
| `/car [model]` | admin | Spawn a vehicle |
| `/dv` | admin | Delete the vehicle you are in, or every vehicle within 5 meters |
| `/dvall`, `/dvp`, `/dvo` | admin | Delete all vehicles, all peds or all objects |
| `/givemoney [id] [moneytype] [amount]` | admin | Add money |
| `/setmoney [id] [moneytype] [amount]` | admin | Set money |
| `/setjob [id] [job] [grade]` | admin | Set a player's job |
| `/setgang [id] [gang] [grade]` | admin | Set a player's gang |
| `/job` | everyone | Show your job and duty state |
| `/gang` | everyone | Show your gang |
| `/ooc [message]` | everyone | Out-of-character chat, visible to nearby players (and to admins who opted in) |
| `/me [message]` | everyone | Show a 3D text above your character |

## Adding a command

```lua
UQCore.Commands.Add(name, help, arguments, argsrequired, callback, permission, ...)
```

| Parameter | Description |
|---|---|
| `name` | Command name without the slash |
| `help` | Help text shown in the chat suggestion |
| `arguments` | List of `{ name = 'id', help = 'Player id' }` shown as suggestions |
| `argsrequired` | If `true`, the command is refused when fewer arguments than `arguments` are given |
| `callback` | `function(source, args, rawCommand)` |
| `permission` | Permission group, defaults to `'user'`. Anything other than `'user'` makes the command restricted |
| `...` | Extra permission groups that may also use the command |

```lua
UQCore.Commands.Add('heal', 'Heal a player (admin only)', {
    { name = 'id', help = 'Player id' }
}, true, function(source, args)
    local target = UQCore.Functions.GetPlayer(tonumber(args[1]))
    if not target then
        return UQCore.Functions.Notify(source, 'Player not online', 'error')
    end
    TriggerClientEvent('myscript:client:heal', target.PlayerData.source)
end, 'admin', 'mod')
```

The core creates an ace `command.<name>` for each permission group, so you can also manage access from `server.cfg`.

## Intercepting commands

Before a command runs, the core triggers `UQCore:Server:PreCommandExecution` with `(source, name, args, rawCommand)`. Cancel the event with `CancelEvent()` to stop the command:

```lua
AddEventHandler('UQCore:Server:PreCommandExecution', function(source, name, args, rawCommand)
    if name == 'car' and not isStaffOnDuty(source) then
        CancelEvent()
    end
end)
```

## Refreshing suggestions

`UQCore.Commands.Refresh(source)` rebuilds the chat suggestion list for a player based on the commands they are allowed to use.
