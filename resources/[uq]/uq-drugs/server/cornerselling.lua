local StolenDrugs = {}

local function getAvailableDrugs(source)
    local AvailableDrugs = {}
    local Player = exports['uq-core']:GetPlayer(source)

    if not Player then return nil end

    for k in pairs(Config.DrugsPrice) do
        local item = Player.GetItemByName(k)

        if item then
            AvailableDrugs[#AvailableDrugs + 1] = {
                item = item.name,
                amount = item.amount,
                label = sharedItems[item.name]['label']
            }
        end
    end
    return table.type(AvailableDrugs) ~= 'empty' and AvailableDrugs or nil
end

UQCore.Functions.CreateCallback('uq-drugs:server:cornerselling:getAvailableDrugs', function(source, cb)
    cb(getAvailableDrugs(source))
end)

RegisterNetEvent('uq-drugs:server:giveStealItems', function(drugType, amount)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player or StolenDrugs == {} then return end
    for k, v in pairs(StolenDrugs) do
        if drugType == v.item and amount == v.amount then
            exports['uq-inventory']:AddItem(src, drugType, amount, false, false, 'uq-drugs:server:giveStealItems')
            table.remove(StolenDrugs, k)
        end
    end
end)

RegisterNetEvent('uq-drugs:server:sellCornerDrugs', function(drugType, amount, price)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local availableDrugs = getAvailableDrugs(src)
    if not availableDrugs or not Player then return end
    local item = availableDrugs[drugType].item
    local hasItem = Player.GetItemByName(item)
    if hasItem.amount >= amount then
        TriggerClientEvent('UQCore:Notify', src, Lang:t('success.offer_accepted'), 'success')
        exports['uq-inventory']:RemoveItem(src, item, amount, false, 'uq-drugs:server:sellCornerDrugs')
        Player.AddMoney('cash', price, 'uq-drugs:server:sellCornerDrugs')
        TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[item], 'remove')
        TriggerClientEvent('uq-drugs:client:refreshAvailableDrugs', src, getAvailableDrugs(src))
    else
        TriggerClientEvent('uq-drugs:client:cornerselling', src)
    end
end)

RegisterNetEvent('uq-drugs:server:robCornerDrugs', function(drugType, amount)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local availableDrugs = getAvailableDrugs(src)
    if not availableDrugs or not Player then return end
    local item = availableDrugs[drugType].item
    exports['uq-inventory']:RemoveItem(src, item, amount, false, 'uq-drugs:server:robCornerDrugs')
    table.insert(StolenDrugs, { item = item, amount = amount })
    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[item], 'remove')
    TriggerClientEvent('uq-drugs:client:refreshAvailableDrugs', src, getAvailableDrugs(src))
end)
