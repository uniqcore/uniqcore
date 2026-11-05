# Player data

Every loaded character has a `PlayerData` table. On the server it lives inside the [Player object](../server/player-object.md); on the client it is kept in sync automatically.

```lua
-- server
local Player = UQCore.Functions.GetPlayer(source)
local data = Player.PlayerData

-- client
local data = UQCore.Functions.GetPlayerData()
```

## Structure

| Field | Description |
|---|---|
| `citizenid` | Unique character id |
| `cid` | Character slot number |
| `license` | Rockstar license of the owner |
| `name` | Player name |
| `source` | Server id (server side) |
| `optin` | Opt-in state |
| `money` | Table of money types, for example `{ cash = 500, bank = 5000, crypto = 0 }` |
| `charinfo` | `firstname`, `lastname`, `birthdate`, `gender`, `nationality`, `phone`, `account` |
| `job` | `name`, `label`, `payment`, `type`, `onduty`, `isboss`, `grade = { name, level }` |
| `gang` | `name`, `label`, `isboss`, `grade = { name, level }` |
| `metadata` | Free-form per-character values (see below) |
| `position` | Last saved position |
| `items` | Inventory items |

## Default metadata

`hunger`, `thirst`, `stress`, `isdead`, `inlaststand`, `armor`, `ishandcuffed`, `tracker`, `injail`, `jailitems`, `status`, `phone`, `rep`, `currentapartment`, `callsign`, `bloodtype`, `fingerprint`, `walletid`, `criminalrecord`, `licences` (`driver`, `business`, `weapon`), `inside`, `phonedata`.

Read and write metadata with the Player object:

```lua
Player.Functions.SetMetaData('stress', 20)
local stress = Player.Functions.GetMetaData('stress')
```

## Changing the defaults

Defaults for new characters are defined in `UQCore.Config.Player.PlayerDefaults` in `uq-core/config.lua`. A default can be a plain value, a table, or a function that returns a value (used for generated values such as `citizenid` or `phone`).

```lua
UQCore.Config.Player.PlayerDefaults.metadata.myflag = false
```

Defaults are applied recursively: existing characters receive any missing fields the next time they load.

## Listening for changes

* Server: `UQCore:Server:OnPlayerUpdated` – see [Server events](../server/events.md)
* Client: `UQCore:Client:OnPlayerUpdated` – see [Client events](../client/events.md)
