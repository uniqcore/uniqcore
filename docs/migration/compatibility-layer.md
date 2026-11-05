# Compatibility layer

Third-party scripts written for QBCore use `QBCore:*` events and the `qb-core` resource name. UniqCore keeps them working with three mechanisms.

## 1. Resource aliases

`uq-core`, `uq-inventory`, `uq-menu`, `uq-input` and `uq-target` declare `provide 'qb-...'` in their manifests. A script that depends on or calls `qb-core` therefore resolves to `uq-core`.

```lua
-- works unchanged in a legacy script
local QBCore = exports['qb-core']:GetCoreObject()
```

## 2. Event bridge

`uq-core/shared/compat.lua` mirrors events in both directions:

* **Emit** – whenever the core (or a resource that includes the bridge) triggers a `UQCore:*` event, the matching `QBCore:*` event is triggered too. Old scripts that listen to `QBCore:Client:OnPlayerLoaded` keep working.
* **Handle** – events that old scripts send *into* the core are also registered under their `QBCore:*` name.
* **Outward events** – events the core both handles and emits (for example `OnPlayerLoaded`, `OnPlayerUpdated`, `OnSharedUpdate`, `PvpHasToggled`, `Server:OnPlayerUpdated`) are mirrored on emit only. The core handler stays registered under the `UQCore:*` name, so it runs once.

{% hint style="warning" %}
A script that **triggers** one of the outward events under the `QBCore:` name will not reach the core handler. Use the `UQCore:` name, or convert the script with `tools/uq-convert.py`.
{% endhint %}

### Using the bridge in your own resource

```lua
shared_script '@uq-core/shared/compat.lua'
```

This gives the resource mirror-only behavior: its `UQCore:*` events are also emitted as `QBCore:*`.

### Disabling the bridge

Remove `shared/compat.lua` from the `shared_scripts` list of `uq-core`.

## 3. Legacy function names

Some QBCore names are kept as aliases, for example `UQCore.Functions.GetQBPlayers` (alias of `GetUQPlayers`). The `qbadmin.join` ace is still accepted next to `uqadmin.join`.

## Converting scripts

To move a script to native UniqCore naming instead of relying on the bridge:

```bash
python tools/uq-convert.py /path/to/resource --dry-run
python tools/uq-migrate.py convert /path/to/resources --only my-script --dry-run
```

See [Migrating from QBCore](../MIGRATION.md) for the full workflow.
