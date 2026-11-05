# Resource overview

UniqCore ships 57 `uq-*` resources in `resources/[uq]`, plus two bridge resources. Every resource is a drop-in replacement for its QBCore counterpart and keeps the same behavior under the `uq-` name.

## Core & player

| Resource | Description |
|---|---|
| `uq-core` | Core resource for the framework, contains all the core functionality and features |
| `uq-multicharacter` | Allows players to create multiple characters |
| `uq-spawn` | Allows players to select a spawn point from a list of available locations |
| `uq-loading` | Loading screen |
| `uq-apartments` | Provides players with an apartment on server join |
| `uq-clothing` | A menu providing players the ability to change their clothing and accessories |
| `uq-hud` | Heads-up display letting players track their hunger, thirst, stress, and more |
| `uq-cityhall` | Allows players to purchase id cards and licenses or change their job |
| `uq-scoreboard` | Allows players to view a menu that displays various information about the server and players |

## Interface libraries

| Resource | Description |
|---|---|
| `uq-menu` | Menu of options for players to interact with to do certain tasks |
| `uq-input` | Menu that allows players to input information for various things |
| `uq-radialmenu` | Allows players quick access to a menu for various actions |
| `uq-target` | Allows players to interact with various objects and entities in the world |
| `uq-minigames` | Various minigames that can be used for players to complete |
| `uq-interior` | Collection of shell models with exports for creating them |

## Economy & items

| Resource | Description |
|---|---|
| `uq-inventory` | Player inventory system providing a variety of features for storing and managing items |
| `uq-banking` | Allows players to deposit/withdraw money from their bank/job account and create shared accounts |
| `uq-shops` | Allows players to purchase items from various shops around the map |
| `uq-pawnshop` | Allows players to sell items for money |
| `uq-crafting` | Allows players to craft items and earn experience |
| `uq-management` | Employee management system allowing players to hire/fire other players |

## Vehicles

| Resource | Description |
|---|---|
| `uq-vehicleshop` | Allows players to purchase vehicles and manage shops through a job |
| `uq-vehiclesales` | Allows players to set their vehicles on display for sale to other players |
| `uq-garages` | Allows players to store their vehicles in garages and withdraw job vehicles |
| `uq-vehiclekeys` | Manages vehicle doors and keys for players to lock/unlock them |
| `uq-fuel` | A simple Fuel System for FiveM |
| `uq-mechanicjob` | Allows players to repair/customize vehicles through a specified job |
| `uq-lapraces` | Allows players to create vehicle races to compete in for money |
| `uq-streetraces` | Allows players to compete in quick vehicle races with wagers |
| `uq-scrapyard` | Allows players to scrap cars for money |

## Jobs

| Resource | Description |
|---|---|
| `uq-policejob` | Provides police tools, evidence, job and more functionality for players to use as a cop |
| `uq-ambulancejob` | Player health, death, and wounding system with ems job |
| `uq-busjob` | Allows players to work as a bus driver and pickup npcs around the map |
| `uq-taxijob` | Allows players to work as a taxi driver and pickup npcs around the map |
| `uq-towjob` | Allows players to tow vehicles around the map for money |
| `uq-garbagejob` | Allows players to collect garbage for money |
| `uq-recyclejob` | Allows players to work in the recycling plant for money |
| `uq-hotdogjob` | Allows players to sell hotdogs to npcs for money |
| `uq-newsjob` | Allows players to play as a news reporter and access the equipment for it |
| `uq-vineyard` | Allows players to work at the vineyard for items to sell |
| `uq-diving` | Allows players to dive and search for materials underwater to sell |

## Crime

| Resource | Description |
|---|---|
| `uq-bankrobbery` | Allows players to rob banks and blow up power stations |
| `uq-houserobbery` | Allows players to rob houses for items to sell |
| `uq-jewelery` | Allows players to rob jewelry stores for items to sell |
| `uq-storerobbery` | Allows players to rob various stores on the map for money and items |
| `uq-truckrobbery` | Allows players to rob specific trucks for money and items |
| `uq-drugs` | Allows players to deliver packages and sell drugs to npcs |
| `uq-weed` | Allows players to grow weed plants in their house to harvest for items to sell |
| `uq-prison` | Allows players to be jailed, escape from jail and work in jail |

## World & utilities

| Resource | Description |
|---|---|
| `uq-houses` | Housing system for players using shells and furniture items to decorate their homes |
| `uq-doorlock` | Door management system allowing players to lock and unlock doors |
| `uq-weapons` | Manages all weapon logic for ammo, attachments, and more |
| `uq-weathersync` | Syncs the time & weather for all players on the server and allows editing by command |
| `uq-radio` | Radio system |
| `uq-phone` | Allows players to access a phone to interact with various apps and features |
| `uq-adminmenu` | Provides a menu for server and player management |
| `uq-smallresources` | Various small code snippets compiled into one resource for ease of use |

## Bridge resources

| Resource | Description |
|---|---|
| `qbx_core` | Lets Qbox (`qbx_core`) scripts run on UniqCore, see [Qbox bridge](../QBOX.md) |
| `es_extended` | Lets ESX scripts run on UniqCore, see [ESX bridge](../ESX.md) |

## Provided names

Some resources declare `provide` so scripts written for QBCore find them under the old name:

| UniqCore resource | Also answers to |
|---|---|
| `uq-core` | `qb-core` |
| `uq-inventory` | `qb-inventory` |
| `uq-menu` | `qb-menu` |
| `uq-input` | `qb-input` |
| `uq-target` | `qb-target` |

## Start order

```
ensure oxmysql
ensure PolyZone
ensure progressbar
ensure menuv
ensure uq-core
ensure uq-loading
ensure uq-multicharacter
ensure uq-spawn
ensure [uq]
```

See `server.cfg.example` for a complete file.
