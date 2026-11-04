local UQCore = exports['uq-core']:GetCoreObject({ 'Functions' })
local sharedItems = exports['uq-core']:GetShared('Items')

local function exploitBan(id, reason)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        {
            GetPlayerName(id),
            UQCore.Functions.GetIdentifier(id, 'license'),
            UQCore.Functions.GetIdentifier(id, 'discord'),
            UQCore.Functions.GetIdentifier(id, 'ip'),
            reason,
            2147483647,
            'uq-pawnshop'
        })
    TriggerEvent('uq-log:server:CreateLog', 'pawnshop', 'Player Banned', 'red',
        string.format('%s was banned by %s for %s', GetPlayerName(id), 'uq-pawnshop', reason), true)
    DropPlayer(id, 'You were permanently banned by the server for: Exploiting')
end

RegisterNetEvent('uq-pawnshop:server:sellPawnItems', function(itemName, itemAmount, itemPrice)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local totalPrice = (tonumber(itemAmount) * itemPrice)
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local dist
    for _, value in pairs(Config.PawnLocation) do
        dist = #(playerCoords - value.coords)
        if #(playerCoords - value.coords) < 2 then
            dist = #(playerCoords - value.coords)
            break
        end
    end
    if dist > 5 then
        exploitBan(src, 'sellPawnItems Exploiting')
        return
    end
    if exports['uq-inventory']:RemoveItem(src, itemName, tonumber(itemAmount), false, 'uq-pawnshop:server:sellPawnItems') then
        if Config.BankMoney then
            Player.AddMoney('bank', totalPrice, 'uq-pawnshop:server:sellPawnItems')
        else
            Player.AddMoney('cash', totalPrice, 'uq-pawnshop:server:sellPawnItems')
        end
        TriggerClientEvent('UQCore:Notify', src, Lang:t('success.sold', { value = tonumber(itemAmount), value2 = sharedItems[itemName].label, value3 = totalPrice }), 'success')
        TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[itemName], 'remove')
    else
        TriggerClientEvent('UQCore:Notify', src, Lang:t('error.no_items'), 'error')
    end
    TriggerClientEvent('uq-pawnshop:client:openMenu', src)
end)

RegisterNetEvent('uq-pawnshop:server:meltItemRemove', function(itemName, itemAmount, item)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if exports['uq-inventory']:RemoveItem(src, itemName, itemAmount, false, 'uq-pawnshop:server:meltItemRemove') then
        TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[itemName], 'remove')
        local meltTime = (tonumber(itemAmount) * item.time)
        TriggerClientEvent('uq-pawnshop:client:startMelting', src, item, tonumber(itemAmount), (meltTime * 60000 / 1000))
        TriggerClientEvent('UQCore:Notify', src, Lang:t('info.melt_wait', { value = meltTime }), 'primary')
    else
        TriggerClientEvent('UQCore:Notify', src, Lang:t('error.no_items'), 'error')
    end
end)

RegisterNetEvent('uq-pawnshop:server:pickupMelted', function(item)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local dist
    for _, value in pairs(Config.PawnLocation) do
        dist = #(playerCoords - value.coords)
        if #(playerCoords - value.coords) < 2 then
            dist = #(playerCoords - value.coords)
            break
        end
    end
    if dist > 5 then
        exploitBan(src, 'pickupMelted Exploiting')
        return
    end
    for _, v in pairs(item.items) do
        local meltedAmount = v.amount
        for _, m in pairs(v.item.reward) do
            local rewardAmount = m.amount
            if exports['uq-inventory']:AddItem(src, m.item, (meltedAmount * rewardAmount), false, false, 'uq-pawnshop:server:pickupMelted') then
                TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[m.item], 'add')
                TriggerClientEvent('UQCore:Notify', src, Lang:t('success.items_received', { value = (meltedAmount * rewardAmount), value2 = sharedItems[m.item].label }), 'success')
                TriggerClientEvent('uq-pawnshop:client:resetPickup', src)
            else
                TriggerClientEvent('UQCore:Notify', src, Lang:t('error.inventory_full', { value = sharedItems[m.item].label }), 'warning', 7500)
            end
        end
    end
    TriggerClientEvent('uq-pawnshop:client:openMenu', src)
end)

UQCore.Functions.CreateCallback('uq-pawnshop:server:getInv', function(source, cb)
    local Player = exports['uq-core']:GetPlayer(source)
    local inventory = Player.PlayerData.items
    return cb(inventory)
end)
