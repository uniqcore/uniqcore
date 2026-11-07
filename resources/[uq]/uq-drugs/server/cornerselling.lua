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
    local stolen = StolenDrugs[src]
    if not Player or not stolen then return end
    if drugType ~= stolen.item or amount ~= stolen.amount then return end
    StolenDrugs[src] = nil
    exports['uq-inventory']:AddItem(src, stolen.item, stolen.amount, false, false, 'uq-drugs:server:giveStealItems')
end)

RegisterNetEvent('uq-drugs:server:sellCornerDrugs', function(drugType, amount, price)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local availableDrugs = getAvailableDrugs(src)
    if not availableDrugs or not Player then return end
    amount = tonumber(amount)
    price = tonumber(price)
    if not amount or not price or amount ~= math.floor(amount) or amount < 1 or amount > 15 then return end
    local drug = availableDrugs[drugType]
    if not drug then return end
    local item = drug.item
    local priceData = Config.DrugsPrice[item]
    if not priceData then return end
    -- the client rolls the price (3-10 per bag when scammed, otherwise min-max per bag); reject anything outside that range
    if price < 3 * amount or price > math.max(priceData.max, 10) * amount then return end
    local hasItem = Player.GetItemByName(item)
    if hasItem and hasItem.amount >= amount then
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
    amount = tonumber(amount)
    if not amount or amount ~= math.floor(amount) or amount < 1 or amount > 15 then return end
    local drug = availableDrugs[drugType]
    if not drug then return end
    local item = drug.item
    if not exports['uq-inventory']:RemoveItem(src, item, amount, false, 'uq-drugs:server:robCornerDrugs') then return end
    StolenDrugs[src] = { item = item, amount = amount }
    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[item], 'remove')
    TriggerClientEvent('uq-drugs:client:refreshAvailableDrugs', src, getAvailableDrugs(src))
end)
