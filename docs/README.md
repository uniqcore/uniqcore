---
description: Open-source roleplay framework for FiveM, forked from QBCore.
---

# Introduction

**UniqCore** is an open-source roleplay framework for FiveM. It started as a fork of the QBCore Framework (GPL-3.0) and continues the ecosystem under its own name, with its own core, its own resource set and a compatibility layer so existing QBCore scripts keep working.

{% hint style="warning" %}
UniqCore is currently **v0.1.0 (pre-release)**. The rename is complete and statically checked, but the framework has not been through full in-game testing yet. Test on a staging server first.
{% endhint %}

## What you get

* **`uq-core`** – the core framework: players, jobs, gangs, items, vehicles, commands, callbacks, permissions
* **57 ready-to-use `uq-*` resources** – multicharacter, spawn, inventory, HUD, target, menu, input, radial menu, banking, apartments, houses, garages, vehicle shop, police, ambulance, mechanic and more
* **One-file database install** – `sql/install.sql` (safe to re-run)
* **QBCore compatibility layer** – `qb-core` is provided by `uq-core`, and `QBCore:*` events are mirrored to `UQCore:*`
* **Bridges** – run Qbox (`qbx_core`) and ESX (`es_extended`) scripts on UniqCore
* **Tools** – `uq-convert` and `uq-migrate` to convert and migrate third-party resources and existing servers

## Where to start

| I want to... | Go to |
|---|---|
| Understand the naming and layout | [Overview](getting-started/overview.md) |
| Install UniqCore on a server | [Installation](INSTALL.md) |
| Move an existing QBCore server | [Migrating from QBCore](MIGRATION.md) |
| Write my own script | [Server functions](server/functions.md), [Client functions](client/functions.md) |
| Add items, jobs, gangs or vehicles | [Shared data](core/shared-data.md) |
| Tune the framework | [Core configuration](core/config.md) |

## Quick example

```lua
-- server side
local UQCore = exports['uq-core']:GetCoreObject()

RegisterCommand('bonus', function(source)
    local Player = UQCore.Functions.GetPlayer(source)
    if not Player then return end

    Player.Functions.AddMoney('cash', 500, 'daily-bonus')
    UQCore.Functions.Notify(source, 'You received $500', 'success')
end, false)
```

## Community and source

* Source code: [github.com/uniqcore/uniqcore](https://github.com/uniqcore/uniqcore)
* License: GPL-3.0 – see [License and credits](about/license.md)
