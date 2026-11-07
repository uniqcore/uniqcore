local UQCore = exports['uq-core']:GetCoreObject({ 'Functions' })
local sharedItems = exports['uq-core']:GetShared('Items')

-- Functions

local function IncreasePlayerXP(source, xpGain, xpType)
    local Player = exports['uq-core']:GetPlayer(source)
    if Player then
        local currentXP = Player.GetRep(xpType)
        local newXP = currentXP + xpGain
        Player.AddRep(xpType, newXP)
        TriggerClientEvent('UQCore:Notify', source, string.format(Lang:t('notifications.xpGain'), xpGain, xpType), 'success')
    end
end

-- Callbacks

UQCore.Functions.CreateCallback('crafting:getPlayerInventory', function(source, cb)
    local player = exports['uq-core']:GetPlayer(source)
    if player then
        cb(player.PlayerData.items)
    else
        cb({})
    end
end)

-- Events
local placedBenches = {}

local function isBench(benchType)
    return type(benchType) == 'string' and type(Config[benchType]) == 'table' and Config[benchType].object ~= nil and sharedItems[benchType] ~= nil
end

AddEventHandler('playerDropped', function()
    placedBenches[source] = nil
end)

RegisterServerEvent('uq-crafting:server:removeMaterials', function(itemName, amount)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if Player then
        exports['uq-inventory']:RemoveItem(src, itemName, amount, false, 'uq-crafting:server:removeMaterials')
        TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[itemName], 'remove')
    end
end)

RegisterNetEvent('uq-crafting:server:removeCraftingTable', function(benchType)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player or not isBench(benchType) then return end
    if not exports['uq-inventory']:RemoveItem(src, benchType, 1, false, 'uq-crafting:server:removeCraftingTable') then return end
    placedBenches[src] = placedBenches[src] or {}
    placedBenches[src][benchType] = (placedBenches[src][benchType] or 0) + 1
    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[benchType], 'remove')
    TriggerClientEvent('UQCore:Notify', src, Lang:t('notifications.tablePlace'), 'success')
end)

RegisterNetEvent('uq-crafting:server:addCraftingTable', function(benchType)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player or not isBench(benchType) then return end
    local placed = placedBenches[src] and placedBenches[src][benchType] or 0
    if placed < 1 then return end
    if not exports['uq-inventory']:AddItem(src, benchType, 1, false, false, 'uq-crafting:server:addCraftingTable') then return end
    placedBenches[src][benchType] = placed - 1
    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[benchType], 'add')
end)

RegisterNetEvent('uq-crafting:server:receiveItem', function(benchType, craftedItem, amountToCraft)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end

    local benchConfig = Config[benchType]
    if not benchConfig or type(benchConfig.recipes) ~= 'table' then return end

    amountToCraft = tonumber(amountToCraft)
    if not amountToCraft or amountToCraft <= 0 then return end

    local recipe
    for _, configuredRecipe in pairs(benchConfig.recipes) do
        if configuredRecipe.item == craftedItem then
            recipe = configuredRecipe
            break
        end
    end
    if not recipe then return end

    local xpType = benchConfig.xpType or 'craftingrep'
    local currentXP = Player.PlayerData and Player.PlayerData.metadata and Player.PlayerData.metadata[xpType] or 0
    if (recipe.xpRequired or 0) > currentXP then return end

    for _, requiredItem in ipairs(recipe.requiredItems or {}) do
        local totalRequiredAmount = requiredItem.amount * amountToCraft
        if not exports['uq-inventory']:RemoveItem(src, requiredItem.item, totalRequiredAmount, false, 'uq-crafting:server:receiveItem') then
            return
        end
        TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[requiredItem.item], 'remove')
    end

    if not exports['uq-inventory']:AddItem(src, craftedItem, amountToCraft, false, false, 'uq-crafting:server:receiveItem') then return end

    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[craftedItem], 'add')
    TriggerClientEvent('UQCore:Notify', src, string.format(Lang:t('notifications.craftMessage'), sharedItems[craftedItem].label), 'success')
    IncreasePlayerXP(src, (recipe.xpGain or 0) * amountToCraft, xpType)
end)

-- Items

for benchType, v in pairs(Config) do
    if type(v) == 'table' then
        UQCore.Functions.CreateUseableItem(benchType, function(source)
            TriggerClientEvent('uq-crafting:client:useCraftingTable', source, benchType)
        end)
    end
end
