local UQCore = exports['uq-core']:GetCoreObject({ 'Functions', 'Commands' })

RegisterNetEvent('uq-newsjob:server:addVehicleItems', function(plate)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player or Player.PlayerData.job.name ~= 'reporter' then return end
    if not exports['uq-vehiclekeys']:HasKeys(src, plate) then return end

    exports['uq-inventory']:CreateInventory('trunk-' .. plate)

    for slot, item in pairs(Config.VehicleItems) do
        exports['uq-inventory']:AddItem('trunk-' .. plate, item.name, item.amount, slot, item.info, 'uq-newsjob:vehicleItems')
    end
end)

if Config.UseableItems then
    UQCore.Functions.CreateUseableItem('newscam', function(source)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Cam:ToggleCam', source)
    end)

    UQCore.Functions.CreateUseableItem('newsmic', function(source)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Mic:ToggleMic', source)
    end)

    UQCore.Functions.CreateUseableItem('newsbmic', function(source)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Mic:ToggleBMic', source)
    end)
else
    UQCore.Commands.Add('newscam', 'Grab a news camera', {}, false, function(source, _)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Cam:ToggleCam', source)
    end)

    UQCore.Commands.Add('newsmic', 'Grab a news microphone', {}, false, function(source, _)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Mic:ToggleMic', source)
    end)

    UQCore.Commands.Add('newsbmic', 'Grab a Boom microphone', {}, false, function(source, _)
        local Player = exports['uq-core']:GetPlayer(source)
        if not Player or Player.PlayerData.job.name ~= 'reporter' then return end

        TriggerClientEvent('Mic:ToggleBMic', source)
    end)
end
