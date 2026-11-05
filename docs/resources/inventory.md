# uq-inventory

Player inventory system with stashes, vehicle trunks and gloveboxes, weapon attachments, shops and item drops. It `provide`s `qb-inventory`, so scripts written for QBCore keep working.

## Dependencies

* `uq-core`
* `uq-smallresources` (logging of transfers and history)

## Installation

1. Put `uq-inventory` in the `[uq]` folder
2. Import `uq-inventory.sql` (also included in `sql/install.sql`)
3. `ensure uq-inventory` after `uq-core`

### Migrating from the old inventory

Use the provided `migrate.sql` to move saved stash, trunk and glovebox data into the new `inventories` table. After it succeeds you can delete the old `gloveboxitems`, `stashitems` and `trunkitems` tables.

## Server exports

`identifier` is a server id for players, or an inventory id (stash, trunk, glovebox) for everything else.

```lua
exports['uq-inventory']:AddItem(identifier, item, amount, slot, info, reason)
exports['uq-inventory']:RemoveItem(identifier, item, amount, slot, reason)
exports['uq-inventory']:HasItem(source, items, amount)
```

```lua
-- give a player 3 sandwiches
local added = exports['uq-inventory']:AddItem(source, 'sandwich', 3, false, false, 'shop-purchase')

-- take one away
exports['uq-inventory']:RemoveItem(source, 'sandwich', 1, false, 'eaten')

-- check
if exports['uq-inventory']:HasItem(source, 'phone', 1) then
    -- ...
end
```

Both `AddItem` and `RemoveItem` return `false` if the item does not exist in `UQCore.Shared.Items`.

### Full list of server exports

| Group | Exports |
|---|---|
| Items | `AddItem`, `RemoveItem`, `HasItem`, `CanAddItem`, `UseItem`, `SetItemData` |
| Lookup | `GetItemByName`, `GetItemBySlot`, `GetItemsByName`, `GetItemCount`, `GetFirstSlotByItem`, `GetSlots`, `GetSlotsByItem` |
| Weight | `GetTotalWeight`, `GetFreeWeight` |
| Inventories | `CreateInventory`, `OpenInventory`, `OpenInventoryById`, `CloseInventory`, `GetInventory`, `SetInventory`, `LoadInventory`, `SaveInventory`, `RemoveInventory`, `ClearInventory`, `ClearStash` |
| Shops | `CreateShop`, `OpenShop` |
| Extension | `AddHook`, `RemoveHook`, `AddListener`, `RemoveListener` |

## Items

Items are defined in `uq-core/shared/items.lua`, see [Shared data](../core/shared-data.md). Make an item usable with [`CreateUseableItem`](../server/usable-items.md).

{% hint style="info" %}
The player object does not have item methods. Always go through the inventory exports.
{% endhint %}
