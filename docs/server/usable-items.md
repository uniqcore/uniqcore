# Usable items

Register a function that runs when a player uses an item. The item must exist in `UQCore.Shared.Items` and should have `useable = true`.

```lua
UQCore.Functions.CreateUseableItem('bandage', function(source, item)
    local Player = UQCore.Functions.GetPlayer(source)
    if not Player then return end

    if exports['uq-inventory']:RemoveItem(source, item.name, 1, item.slot, 'used-bandage') then
        TriggerClientEvent('myscript:client:heal', source)
    end
end)
```

`CreateUseableItem` also accepts a table with a `cb` or `callback` function.

## Related functions

| Function | Description |
|---|---|
| `UQCore.Functions.CanUseItem(item)` | Returns the registered entry or `nil` |

The handler receives `(source, item)`, where `item` is the inventory slot data (`name`, `slot`, `info`, ...). The player object has no item add/remove methods; inventory operations are handled by [uq-inventory](../resources/inventory.md).
