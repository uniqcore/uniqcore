# Overview

## Naming

UniqCore keeps the structure of QBCore, so the learning curve is small. Only the names change.

| QBCore | UniqCore |
|---|---|
| `qb-core`, `qb-*` resources | `uq-core`, `uq-*` |
| `QBCore` global / object | `UQCore` |
| `QBCore:Server:*`, `QBCore:Client:*` events | `UQCore:Server:*`, `UQCore:Client:*` |
| `[qb]` resource folder | `[uq]` |
| ace permission `qbadmin.join` | `uqadmin.join` (the old one is still accepted) |

## Repository layout

```
uniqcore/
├─ resources/
│  └─ [uq]/            all uq-* resources (+ qbx_core and es_extended bridges)
├─ sql/
│  ├─ install.sql      one-file database install
│  └─ resources/       per-resource SQL files
├─ tools/              uq-convert.py, uq-migrate.py and test scripts
├─ docs/               this documentation
└─ server.cfg.example  base server.cfg
```

## Getting the core object

Every script talks to the framework through the core object.

```lua
local UQCore = exports['uq-core']:GetCoreObject()
```

You can request only what you need:

```lua
local UQCore = exports['uq-core']:GetCoreObject({ 'Functions', 'Shared' })
```

Allowed filters: `Config`, `Shared`, `ClientCallbacks`, `ServerCallbacks`, `PlayerData`, `Functions`, `Players`, `PlayersByCitizenId`, `Player_Buckets`, `Entity_Buckets`, `UsableItems`, `Commands`.

## Typical resource manifest

```lua
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

shared_scripts { 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { 'server.lua' }

dependency 'uq-core'
```

## Start order

Libraries → `uq-core` → `uq-loading` / `uq-multicharacter` / `uq-spawn` → the rest of `[uq]`. See [Installation](../INSTALL.md).
