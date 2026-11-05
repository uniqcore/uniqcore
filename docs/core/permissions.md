# Permissions

UniqCore uses FiveM ace permissions. The core creates one principal per group listed in `UQCore.Config.Server.Permissions` (`god`, `admin`, `mod` by default) and attaches the matching command aces to it.

## Giving a player a group

In `server.cfg`:

```
add_principal identifier.license:YOUR_LICENSE group.admin
```

Or at runtime with the command (see [Commands](../server/commands.md)):

```
/addpermission [id] [permission]
/removepermission [id] [permission]
```

Or from code:

```lua
UQCore.Functions.AddPermission(source, 'admin')
UQCore.Functions.RemovePermission(source, 'admin')
UQCore.Functions.HasPermission(source, 'admin')
UQCore.Functions.GetPermission(source)
```

## Joining a closed server

When `UQCore.Config.Server.Closed` is `true`, only players with the ace `uqadmin.join` can connect:

```
add_ace group.admin uqadmin.join allow
```

The legacy ace `qbadmin.join` is still accepted.

## Whitelist

Set `UQCore.Config.Server.Whitelist = true` and choose which permission may join with `UQCore.Config.Server.WhitelistPermission`. Check it from code with `UQCore.Functions.IsWhitelisted(source)`.

## Command permissions

Every command registered with `UQCore.Commands.Add` is restricted unless its permission is `'user'`. See [Commands](../server/commands.md#adding-a-command).
