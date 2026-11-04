-----------------------
----   Variables   ----
-----------------------
local UQCore = exports['uq-core']:GetCoreObject({ 'Functions', 'Commands' })
local sharedItems = exports['uq-core']:GetShared('Items')

local function Trim(value)
    return value and value:match('^%s*(.-)%s*$') or value
end

local VehicleList = {}

-----------------------
----   Threads     ----
-----------------------

-----------------------
---- Server Events ----
-----------------------

-- Event to give keys. receiver can either be a single id, or a table of ids.
-- Must already have keys to the vehicle, trigger the event from the server, or pass forcegive paramter as true.
RegisterNetEvent('uq-vehiclekeys:server:GiveVehicleKeys', function(receiver, plate)
    local giver = source

    if HasKeys(giver, plate) then
        TriggerClientEvent('UQCore:Notify', giver, Lang:t('notify.vgkeys'), 'success')
        if type(receiver) == 'table' then
            for _, r in ipairs(receiver) do
                GiveKeys(receiver[r], plate)
            end
        else
            GiveKeys(receiver, plate)
        end
    else
        TriggerClientEvent('UQCore:Notify', giver, Lang:t('notify.ydhk'), 'error')
    end
end)

RegisterNetEvent('uq-vehiclekeys:server:AcquireVehicleKeys', function(vehicleNetId)
    local src = source

    if type(vehicleNetId) ~= 'number' then
        print('AcquireVehicleKeys: expected a vehicle network id. Server side grants should use the GiveKeys export.')
        return
    end

    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if not DoesEntityExist(vehicle) then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(vehicle)) > 7.5 then return end

    GiveKeys(src, Trim(GetVehicleNumberPlateText(vehicle)))
end)

RegisterNetEvent('uq-vehiclekeys:server:RemoveVehicleKeys', function(plate)
    local src = source
    local hasKey = HasKeys(src, plate)
    if not hasKey then return end

    RemoveKeys(src, plate)
end)

RegisterNetEvent('uq-vehiclekeys:server:breakLockpick', function(itemName)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return end
    if not (itemName == 'lockpick' or itemName == 'advancedlockpick') then return end
    if exports['uq-inventory']:RemoveItem(source, itemName, 1, false, 'uq-vehiclekeys:server:breakLockpick') then
        TriggerClientEvent('uq-inventory:client:ItemBox', source, sharedItems[itemName], 'remove')
    end
end)

RegisterNetEvent('uq-vehiclekeys:server:setVehLockState', function(vehNetId, state)
    SetVehicleDoorsLocked(NetworkGetEntityFromNetworkId(vehNetId), state)
end)

UQCore.Functions.CreateCallback('uq-vehiclekeys:server:GetVehicleKeys', function(source, cb)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return cb({}) end
    local citizenid = Player.PlayerData.citizenid
    local keysList = {}
    for plate, citizenids in pairs(VehicleList) do
        if citizenids[citizenid] then
            keysList[plate] = true
        end
    end
    if Player.PlayerData.metadata['vehicleKeys'] and Config.PersistentKeys then
        for plate in pairs(Player.PlayerData.metadata['vehicleKeys']) do
            keysList[plate] = true
        end
    end
    cb(keysList)
end)

UQCore.Functions.CreateCallback('uq-vehiclekeys:server:checkPlayerOwned', function(_, cb, plate)
    local playerOwned = false
    if VehicleList[plate] then
        playerOwned = true
    end
    cb(playerOwned)
end)

-----------------------
----   Functions   ----
-----------------------

function GiveKeys(id, plate)
    local Player = exports['uq-core']:GetPlayer(id)
    if not Player then return end
    local citizenid = Player.PlayerData.citizenid

    if not plate then
        if GetVehiclePedIsIn(GetPlayerPed(id), false) ~= 0 then
            plate = Trim(GetVehicleNumberPlateText(GetVehiclePedIsIn(GetPlayerPed(id), false)))
        else
            return
        end
    end

    if not VehicleList[plate] then VehicleList[plate] = {} end
    VehicleList[plate][citizenid] = true

    local oldKeys = Player.PlayerData.metadata['vehicleKeys'] or {}
    oldKeys[plate] = true
    Player.SetMetaData('vehicleKeys', oldKeys)

    TriggerClientEvent('UQCore:Notify', id, Lang:t('notify.vgetkeys'))
    TriggerClientEvent('uq-vehiclekeys:client:AddKeys', id, plate)
end

exports('GiveKeys', GiveKeys)

function RemoveKeys(id, plate)
    local Player = exports['uq-core']:GetPlayer(id)
    if not Player then return end
    local citizenid = Player.PlayerData.citizenid

    if VehicleList[plate] and VehicleList[plate][citizenid] then
        VehicleList[plate][citizenid] = nil
    end

    local oldKeys = Player.PlayerData.metadata['vehicleKeys'] or {}
    oldKeys[plate] = nil
    Player.SetMetaData('vehicleKeys', oldKeys)

    TriggerClientEvent('uq-vehiclekeys:client:RemoveKeys', id, plate)
end

exports('RemoveKeys', RemoveKeys)

function HasKeys(id, plate)
    local Player = exports['uq-core']:GetPlayer(id)
    if not Player then return false end
    local citizenid = Player.PlayerData.citizenid

    if VehicleList[plate] and VehicleList[plate][citizenid] then
        return true
    end

    if Player.PlayerData.metadata['vehicleKeys'] and Config.PersistentKeys and Player.PlayerData.metadata['vehicleKeys'][plate] then
        return true
    end

    return false
end

exports('HasKeys', HasKeys)

UQCore.Commands.Add('givekeys', Lang:t('addcom.givekeys'), { { name = Lang:t('addcom.givekeys_id'), help = Lang:t('addcom.givekeys_id_help') } }, false, function(source, args)
    local src = source
    TriggerClientEvent('uq-vehiclekeys:client:GiveKeys', src, tonumber(args[1]))
end)

UQCore.Commands.Add('addkeys', Lang:t('addcom.addkeys'), { { name = Lang:t('addcom.addkeys_id'), help = Lang:t('addcom.addkeys_id_help') }, { name = Lang:t('addcom.addkeys_plate'), help = Lang:t('addcom.addkeys_plate_help') } }, true, function(source, args)
    local src = source
    if not args[1] or not args[2] then
        TriggerClientEvent('UQCore:Notify', src, Lang:t('notify.fpid'))
        return
    end
    GiveKeys(tonumber(args[1]), args[2])
end, 'admin')

UQCore.Commands.Add('removekeys', Lang:t('addcom.rkeys'), { { name = Lang:t('addcom.rkeys_id'), help = Lang:t('addcom.rkeys_id_help') }, { name = Lang:t('addcom.rkeys_plate'), help = Lang:t('addcom.rkeys_plate_help') } }, true, function(source, args)
    local src = source
    if not args[1] or not args[2] then
        TriggerClientEvent('UQCore:Notify', src, Lang:t('notify.fpid'))
        return
    end
    RemoveKeys(tonumber(args[1]), args[2])
end, 'admin')
