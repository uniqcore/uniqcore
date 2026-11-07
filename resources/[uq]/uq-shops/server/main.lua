local Bail = {}

-- Functions

local function checkTable(inputValue, requiredValue)
    if type(inputValue) == 'table' and type(requiredValue) == 'table' then
        for _, v in ipairs(requiredValue) do
            if inputValue[v] then return true end
        end
    elseif type(requiredValue) == 'table' then
        for _, v in ipairs(requiredValue) do
            if v == inputValue then return true end
        end
    elseif type(inputValue) == 'string' and type(requiredValue) == 'string' then
        return inputValue == requiredValue
    elseif type(inputValue) == 'table' and type(requiredValue) == 'string' then
        return inputValue[requiredValue] == true
    elseif type(inputValue) == 'string' and type(requiredValue) == 'table' then
        for _, v in ipairs(requiredValue) do
            if v == inputValue then return true end
        end
    end

    return false
end

local function saveShopInv(shop, products)
    local shopinv = {}
    shopinv[shop] = {}
    shopinv[shop].products = products
    SaveResourceFile(GetCurrentResourceName(), Config.ShopsInvJsonFile, json.encode(shopinv), -1)
end

local function deliveryPay(source, shop)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return end
    local playerPed = GetPlayerPed(source)
    local playerCoords = GetEntityCoords(playerPed)
    local deliverCoords = Config.Locations[shop].delivery
    local distance = #(playerCoords - vector3(deliverCoords.x, deliverCoords.y, deliverCoords.z))
    if distance > 10 then return end
    Player.AddMoney('bank', Config.DeliveryPrice, 'uq-shops:deliveryPay')
    if math.random(100) <= 10 then exports['uq-inventory']:AddItem(source, Config.RewardItem, 1, false, false, 'uq-shops:deliveryPay') end
end

-- Events

-- Deliveries

local lastRestock = {}

RegisterNetEvent('uq-shops:server:RestockShopItems', function(shop)
    local src = source
    if type(shop) ~= 'string' or not Config.Locations[shop] then return end
    local now = GetGameTimer()
    if lastRestock[src] and now - lastRestock[src] < 45000 then return end
    lastRestock[src] = now
    deliveryPay(src, shop)
    if not Config.Locations[shop].useStock then return end
    local randAmount = math.random(10, 50)
    for k in pairs(Config.Locations[shop].products) do Config.Locations[shop].products[k].amount += randAmount end
    saveShopInv(shop, Config.Locations[shop].products)
    TriggerClientEvent('uq-shops:client:SetShopItems', -1, shop, Config.Locations[shop].products)
end)

-- Server-only: uq-inventory triggers this after a verified purchase. Declared with AddEventHandler
-- (not RegisterNetEvent) so a client can never trigger it and edit shop stock.
AddEventHandler('uq-shops:server:UpdateShopItems', function(shop, itemData, amount)
    if type(shop) ~= 'string' or type(itemData) ~= 'table' or type(amount) ~= 'number' then return end
    if amount ~= amount or amount < 1 or amount ~= math.floor(amount) then return end
    local location = Config.Locations[shop]
    if not location or not location.useStock then return end
    local product = location.products[itemData.slot]
    if not product then return end
    product.amount -= amount
    if product.amount < 0 then
        product.amount = 0
    end
    saveShopInv(shop, Config.Locations[shop].products)
    TriggerClientEvent('uq-shops:client:SetShopItems', -1, shop, Config.Locations[shop].products)
end)

RegisterNetEvent('uq-shops:server:DoBail', function(bool)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    if bool then
        if Player.RemoveMoney('cash', Config.TruckDeposit, 'tow-received-bail') then
            Bail[Player.PlayerData.citizenid] = Config.TruckDeposit
            TriggerClientEvent('UQCore:Notify', src, Lang:t('success.paid_with_cash', { value = Config.TruckDeposit }), 'success')
            TriggerClientEvent('uq-shops:client:SpawnVehicle', src)
        elseif Player.RemoveMoney('bank', Config.TruckDeposit, 'tow-received-bail') then
            Bail[Player.PlayerData.citizenid] = Config.TruckDeposit
            TriggerClientEvent('UQCore:Notify', src, Lang:t('success.paid_with_bank', { value = Config.TruckDeposit }), 'success')
            TriggerClientEvent('uq-shops:client:SpawnVehicle', src)
        else
            TriggerClientEvent('UQCore:Notify', src, Lang:t('error.no_deposit', { value = Config.TruckDeposit }), 'error')
        end
    else
        if Bail[Player.PlayerData.citizenid] then
            Player.AddMoney('cash', Bail[Player.PlayerData.citizenid], 'trucker-bail-paid')
            Bail[Player.PlayerData.citizenid] = nil
            TriggerClientEvent('UQCore:Notify', src, Lang:t('success.refund_to_cash', { value = Config.TruckDeposit }), 'success')
        end
    end
end)

local lastPaySlip = {}

RegisterNetEvent('uq-shops:server:PaySlip', function(drops)
    local src = source
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    local coords = Config.DeliveryLocations['main'].coords
    local distance = #(playerCoords - vector3(coords.x, coords.y, coords.z))
    if distance > 10 then return end
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local completedDrops = math.floor(tonumber(drops) or 0)
    if completedDrops < 1 or completedDrops > (Config.MaxDrops or 30) then return end
    local now = GetGameTimer()
    if lastPaySlip[src] and now - lastPaySlip[src] < 60000 then return end
    lastPaySlip[src] = now
    local payment = Config.DeliveryPrice * completedDrops
    Player.AddMoney('bank', payment, 'trucker-salary')
    Player.AddRep('delivery', completedDrops)
    TriggerClientEvent('UQCore:Notify', src, Lang:t('success.you_earned', { value = payment }), 'success')
end)

-- Opening shops

RegisterNetEvent('uq-shops:server:openShop', function(data)
    local src = source
    local shopName = data.shop
    local shopData = Config.Locations[shopName]
    if not shopData then return end
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local playerData = Player.PlayerData
    local products = shopData.products
    local items = {}

    if shopData.useStock then
        local shopInvJson = json.decode(LoadResourceFile(GetCurrentResourceName(), Config.ShopsInvJsonFile))
        if shopInvJson[shopName] then
            for k, v in pairs(shopInvJson[shopName].products) do
                if products[k] then
                    products[k].amount = v.amount
                end
            end
        end
    end

    for i = 1, #products do
        local curProduct = products[i]
        local addProduct = true

        if curProduct.requiredGrade and playerData.job.grade.level < curProduct.requiredGrade then
            addProduct = false
        end

        if addProduct and curProduct.requiredJob and not checkTable(playerData.job.name, curProduct.requiredJob) then
            addProduct = false
        end

        if addProduct and curProduct.requiredGang and not checkTable(playerData.gang.name, curProduct.requiredGang) then
            addProduct = false
        end

        if addProduct and curProduct.requiredLicense and not checkTable(playerData.metadata['licences'], curProduct.requiredLicense) then
            addProduct = false
        end

        if addProduct then
            curProduct.slot = #items + 1
            items[#items + 1] = curProduct
        end
    end

    exports['uq-inventory']:CreateShop({
        name = shopName,
        label = shopData.label,
        slots = shopData.slots,
        coords = shopData.coords,
        items = items,
    })
    exports['uq-inventory']:OpenShop(src, shopName)
end)
