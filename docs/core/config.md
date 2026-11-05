# Core configuration

The core configuration lives in `resources/[uq]/uq-core/config.lua` and is available at runtime as `UQCore.Config`.

## General

| Key | Default | Description |
|---|---|---|
| `UQCore.Config.MaxPlayers` | `sv_maxclients` (48) | Max players, read from the server convar |
| `UQCore.Config.DefaultSpawn` | `vector4(-1035.71, -2731.87, 12.86, 0.0)` | Default spawn for new characters |
| `UQCore.Config.UpdateInterval` | `5` | How often player data is saved, in minutes |
| `UQCore.Config.StatusInterval` | `5000` | How often hunger/thirst is checked, in milliseconds |

## Money

```lua
UQCore.Config.Money.MoneyTypes = { cash = 500, bank = 5000, crypto = 0 } -- type = start amount
UQCore.Config.Money.DontAllowMinus = { 'cash', 'crypto' }
UQCore.Config.Money.MinusLimit = -5000
UQCore.Config.Money.PayCheckTimeOut = 10
UQCore.Config.Money.PayCheckSociety = false
```

| Key | Description |
|---|---|
| `MoneyTypes` | Account types and their starting amount. Add your own (for example `blackmoney = 0`). Once added to the database a type is not removed automatically |
| `DontAllowMinus` | Money types that can never go negative |
| `MinusLimit` | Lowest balance any money type can reach |
| `PayCheckTimeOut` | Minutes between paychecks |
| `PayCheckSociety` | If `true`, paychecks are paid from the employer's society account (requires `uq-management`) |

## Player

| Key | Default | Description |
|---|---|---|
| `Player.HungerRate` | `4.2` | Rate at which hunger goes down |
| `Player.ThirstRate` | `3.8` | Rate at which thirst goes down |
| `Player.Bloodtypes` | `A+ A- B+ B- AB+ AB- O+ O-` | Blood types assigned to new characters |
| `Player.PlayerDefaults` | see [Player data](player-data.md) | Defaults applied to every new character |

## Server

| Key | Default | Description |
|---|---|---|
| `Server.Closed` | `false` | Closed servers only admit players with ace `uqadmin.join` |
| `Server.ClosedReason` | `'Server Closed'` | Message shown when joining is refused |
| `Server.Whitelist` | `false` | Enable the whitelist |
| `Server.WhitelistPermission` | `'admin'` | Permission that may join while the whitelist is on |
| `Server.PVP` | `true` | Allow players to shoot each other |
| `Server.Discord` | `''` | Discord invite link shown in kick messages |
| `Server.CheckDuplicateLicense` | `true` | Reject a second connection with the same Rockstar license |
| `Server.Permissions` | `{ 'god', 'admin', 'mod' }` | Permission groups the core creates aces for |

## Commands

```lua
UQCore.Config.Commands.OOCColor = { 255, 151, 133 } -- RGB color of /ooc
```

## Notifications

```lua
UQCore.Config.Notify.NotificationStyling = {
    group = false,      -- stack identical notifications with a badge
    position = 'right', -- top-left | top-right | bottom-left | bottom-right | top | bottom | left | right | center
    progress = true     -- show a progress bar
}
```

Notification variants are defined in `UQCore.Config.Notify.VariantDefinitions`: `success`, `primary`, `warning`, `error`, `police` and `ambulance`. Each has a CSS `classes` name and an `icon` (Material Icons or Font Awesome).

## Language

English is the default language. Translation files are in `uq-core/locale/` (for example `tr.lua`, `de.lua`, `fr.lua`). The first locale file loaded by `fxmanifest.lua` defines the phrases, so to switch language replace `'locale/en.lua'` with the file you want in the `shared_scripts` list of `uq-core`:

```lua
shared_scripts {
    'shared/compat.lua',
    'config.lua',
    'shared/locale.lua',
    'locale/tr.lua', -- was 'locale/en.lua'
    'locale/*.lua',
    -- ...
}
```
