# Player object

`UQCore.Functions.GetPlayer(source)` returns a Player object. Methods can be called with either syntax:

```lua
Player.Functions.AddMoney('cash', 100)   -- QBCore style
Player:AddMoney('cash', 100)             -- method style
```

The raw data is in `Player.PlayerData` (see [Player data](../core/player-data.md)). Offline players (from `GetOfflinePlayerByCitizenId`) have the same methods, but nothing is sent to a client.

## Data

| Method | Description |
|---|---|
| `GetPlayerData()` | Returns `PlayerData` |
| `SetPlayerData(key, val)` | Set a top-level `PlayerData` field and sync it |
| `UpdateClient(key?, val?)` | Push a field (or everything when no key is given) to the client. Also fires `UQCore:Server:OnPlayerUpdated` |
| `GetName()` | `firstname lastname` |
| `SetMetaData(meta, val)` | Set a metadata value |
| `GetMetaData(meta)` | Get a metadata value |
| `Save()` | Save to the database |
| `Logout()` | Log the character out |

## Money

| Method | Returns | Description |
|---|---|---|
| `AddMoney(moneytype, amount, reason)` | boolean | Add money. `false` if the money type does not exist |
| `RemoveMoney(moneytype, amount, reason)` | boolean | Remove money. `false` if the type does not exist, would go below zero for types in `DontAllowMinus`, or would pass `MinusLimit` |
| `SetMoney(moneytype, amount, reason)` | boolean | Set the balance |
| `GetMoney(moneytype)` | number | Current balance |

```lua
if Player.Functions.RemoveMoney('bank', 250, 'shop-purchase') then
    -- success
end
```

Each change fires `UQCore:Server:OnMoneyChange` and `UQCore:Client:OnMoneyChange`, see [Server events](events.md).

## Job and gang

| Method | Returns | Description |
|---|---|---|
| `SetJob(job, grade)` | boolean | Set the job. `grade` defaults to `'0'`. `false` if the job does not exist |
| `SetGang(gang, grade)` | boolean | Set the gang. `false` if the gang does not exist |
| `SetJobDuty(onDuty)` | – | Set duty state |

## Reputation

| Method | Description |
|---|---|
| `AddRep(rep, amount)` | Add reputation |
| `RemoveRep(rep, amount)` | Remove reputation |
| `GetRep(rep)` | Get reputation |

## Items and notifications

| Method | Description |
|---|---|
| `HasItem(items, amount)` | Shortcut for `UQCore.Functions.HasItem` |
| `Notify(text, type, length)` | Send a notification to this player |

## Extending the Player object

```lua
UQCore.Functions.AddPlayerMethod(nil, 'GiveBonus', function(self, amount)
    return self.Functions.AddMoney('cash', amount, 'bonus')
end)
```

`Player:AddMethod(name, handler)` and `Player:AddField(name, data)` add to a single player. `AddField` only accepts non-function data.

## Player module

Lower-level functions in `UQCore.Player`:

| Function | Description |
|---|---|
| `Login(source, citizenid, newData)` | Load a character for a source |
| `Logout(source)` | Unload a character |
| `Save(source)` / `SaveOffline(PlayerData)` | Save a character |
| `GetOfflinePlayer(citizenid)` | Load an offline character |
| `GetOfflinePlayerByLicense(license)` | Load an offline character by license |
| `CheckPlayerData(source, PlayerData)` | Fill missing fields from the defaults |
| `CreatePlayer(PlayerData, Offline)` | Build a Player object |
| `DeleteCharacter(source, citizenid)` | Delete a character, with checks |
| `ForceDeleteCharacter(citizenid)` | Delete a character without checks |
| `CreateCitizenId()`, `CreateFingerId()`, `CreateWalletId()`, `CreateSerialNumber()` | Generators for unique ids |
