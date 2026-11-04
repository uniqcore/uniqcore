-- Event Handler

AddEventHandler('chatMessage', function(_, _, message)
    if string.sub(message, 1, 1) == '/' then
        CancelEvent()
        return
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    if not UQCore.Players[src] then return end
    local player = UQCore.Players[src]
    TriggerEvent('uq-log:server:CreateLog', 'joinleave', 'Dropped', 'red', '**' .. GetPlayerName(src) .. '** (' .. player.PlayerData.license .. ') left..' .. '\n **Reason:** ' .. reason)
    player.Functions.Save()
    TriggerEvent('UQCore:Server:PlayerDropped', src)
    TriggerEvent('UQCore:Server:OnPlayerUnload', src)
    UQCore.Player_Buckets[player.PlayerData.license] = nil
    UQCore.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    UQCore.Players[src] = nil
end)

AddEventHandler('onResourceStop', function(resName)
    for i, v in pairs(UQCore.UsableItems) do
        if v.resource == resName then
            UQCore.UsableItems[i] = nil
        end
    end
end)

-- Player Connecting
local readyFunction = MySQL.ready
local databaseConnected, bansTableExists = readyFunction == nil, readyFunction == nil
if readyFunction ~= nil then
    MySQL.ready(function()
        databaseConnected = true

        local DatabaseInfo = UQCore.Functions.GetDatabaseInfo()
        if not DatabaseInfo or not DatabaseInfo.exists then return end

        local result = MySQL.query.await('SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = ? AND TABLE_NAME = "bans";', { DatabaseInfo.database })
        if result and result[1] then
            bansTableExists = true
        end
    end)
end

local function onPlayerConnecting(name, _, deferrals)
    local src = source
    deferrals.defer()

    if UQCore.Config.Server.Closed and not (IsPlayerAceAllowed(src, 'uqadmin.join') or IsPlayerAceAllowed(src, 'qbadmin.join')) then
        return deferrals.done(UQCore.Config.Server.ClosedReason)
    end

    if not databaseConnected then
        return deferrals.done(Lang:t('error.connecting_database_error'))
    end

    if UQCore.Config.Server.Whitelist then
        Wait(0)
        deferrals.update(string.format(Lang:t('info.checking_whitelisted'), name))
        if not UQCore.Functions.IsWhitelisted(src) then
            return deferrals.done(Lang:t('error.not_whitelisted'))
        end
    end

    Wait(0)
    deferrals.update(string.format('Hello %s. Your license is being checked', name))
    local license = UQCore.Functions.GetIdentifier(src, 'license')

    if not license then
        return deferrals.done(Lang:t('error.no_valid_license'))
    elseif UQCore.Config.Server.CheckDuplicateLicense and UQCore.Functions.IsLicenseInUse(license) then
        return deferrals.done(Lang:t('error.duplicate_license'))
    end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.checking_ban'), name))

    if not bansTableExists then
        return deferrals.done(Lang:t('error.ban_table_not_found'))
    end

    local success, isBanned, reason = pcall(UQCore.Functions.IsPlayerBanned, src)
    if not success then return deferrals.done(Lang:t('error.connecting_database_error')) end
    if isBanned then return deferrals.done(reason) end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.join_server'), name))
    deferrals.done()

    TriggerClientEvent('UQCore:Client:SharedUpdate', src, UQCore.Shared)
end

AddEventHandler('playerConnecting', onPlayerConnecting)

-- Open & Close Server (prevents players from joining)

RegisterNetEvent('UQCore:Server:CloseServer', function(reason)
    local src = source
    if UQCore.Functions.HasPermission(src, 'admin') then
        reason = reason or 'No reason specified'
        UQCore.Config.Server.Closed = true
        UQCore.Config.Server.ClosedReason = reason
        for k in pairs(UQCore.Players) do
            if not UQCore.Functions.HasPermission(k, UQCore.Config.Server.WhitelistPermission) then
                UQCore.Functions.Kick(k, reason, nil, nil)
            end
        end
    else
        UQCore.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

RegisterNetEvent('UQCore:Server:OpenServer', function()
    local src = source
    if UQCore.Functions.HasPermission(src, 'admin') then
        UQCore.Config.Server.Closed = false
    else
        UQCore.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

-- Callback Events --

-- Client Callback
RegisterNetEvent('UQCore:Server:TriggerClientCallback', function(name, ...)
    local ClientCallback = UQCore.ClientCallbacks[name .. source]
    if ClientCallback then
        ClientCallback.promise:resolve(...)

        if ClientCallback.callback then
            ClientCallback.callback(...)
        end

        UQCore.ClientCallbacks[name .. source] = nil
    end
end)

-- Server Callback
RegisterNetEvent('UQCore:Server:TriggerCallback', function(name, ...)
    if not UQCore.ServerCallbacks[name] then return end

    local src = source

    UQCore.ServerCallbacks[name](src, function(...)
        TriggerClientEvent('UQCore:Client:TriggerCallback', src, name, ...)
    end, ...)
end)

-- Player

local updateCooldowns = {}
RegisterNetEvent('UQCore:UpdatePlayer', function()
    local src = source
    local now = GetGameTimer()
    if updateCooldowns[src] and (now - updateCooldowns[src]) < 10000 then return end
    updateCooldowns[src] = now
    local Player = UQCore.Functions.GetPlayer(src)
    if not Player then return end
    local newHunger = Player.PlayerData.metadata['hunger'] - UQCore.Config.Player.HungerRate
    local newThirst = Player.PlayerData.metadata['thirst'] - UQCore.Config.Player.ThirstRate
    if newHunger <= 0 then
        newHunger = 0
    end
    if newThirst <= 0 then
        newThirst = 0
    end
    Player.PlayerData.metadata['hunger'] = newHunger
    Player.PlayerData.metadata['thirst'] = newThirst
    Player.Functions.UpdateClient('metadata', Player.PlayerData.metadata)
    TriggerClientEvent('hud:client:UpdateNeeds', src, newHunger, newThirst)
    Player.Functions.Save()
end)

RegisterNetEvent('UQCore:ToggleDuty', function()
    local src = source
    local Player = UQCore.Functions.GetPlayer(src)
    if not Player then return end
    if Player.PlayerData.job.onduty then
        Player.Functions.SetJobDuty(false)
        TriggerClientEvent('UQCore:Notify', src, Lang:t('info.off_duty'))
    else
        Player.Functions.SetJobDuty(true)
        TriggerClientEvent('UQCore:Notify', src, Lang:t('info.on_duty'))
    end

    TriggerEvent('UQCore:Server:SetDuty', src, Player.PlayerData.job.onduty)
    TriggerClientEvent('UQCore:Client:SetDuty', src, Player.PlayerData.job.onduty)
end)

RegisterNetEvent('UQCore:Server:OnPlayerLoaded', function()
    local src = source
    if not UQCore.Players[src] then return end
    TriggerClientEvent('UQCore:Client:OnPlayerLoaded', src)
end)

-- Central server-side data change handler — re-fires legacy events for backward compat
AddEventHandler('UQCore:Server:OnPlayerUpdated', function(src, key, val)
    if key == 'job' then
        TriggerEvent('UQCore:Server:OnJobUpdate', src, val)
    elseif key == 'gang' then
        TriggerEvent('UQCore:Server:OnGangUpdate', src, val)
    elseif key == 'all' then
        TriggerEvent('UQCore:Server:OnJobUpdate', src, val.job)
        TriggerEvent('UQCore:Server:OnGangUpdate', src, val.gang)
    end
end)

-- BaseEvents

-- Vehicles
RegisterServerEvent('baseevents:enteringVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entering'
    }
    TriggerClientEvent('UQCore:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteredVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entered'
    }
    TriggerClientEvent('UQCore:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteringAborted', function()
    local src = source
    TriggerClientEvent('UQCore:Client:AbortVehicleEntering', src)
end)

RegisterServerEvent('baseevents:leftVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Left'
    }
    TriggerClientEvent('UQCore:Client:VehicleInfo', src, data)
end)

-- Non-Chat Command Calling (ex: uq-adminmenu)

RegisterNetEvent('UQCore:CallCommand', function(command, args)
    local src = source
    if not UQCore.Commands.List[command] then return end
    local Player = UQCore.Functions.GetPlayer(src)
    if not Player then return end
    local hasPerm = UQCore.Functions.HasPermission(src, 'command.' .. UQCore.Commands.List[command].name)
    if hasPerm then
        if UQCore.Commands.List[command].argsrequired and #UQCore.Commands.List[command].arguments ~= 0 and not args[#UQCore.Commands.List[command].arguments] then
            TriggerClientEvent('UQCore:Notify', src, Lang:t('error.missing_args2'), 'error')
        else
            UQCore.Commands.List[command].callback(src, args)
        end
    else
        TriggerClientEvent('UQCore:Notify', src, Lang:t('error.no_access'), 'error')
    end
end)

-- Use this for player vehicle spawning
-- Vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
UQCore.Functions.CreateCallback('UQCore:Server:SpawnVehicle', function(source, cb, model, coords, warp)
    local veh = UQCore.Functions.SpawnVehicle(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

-- Use this for long distance vehicle spawning
-- vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
UQCore.Functions.CreateCallback('UQCore:Server:CreateVehicle', function(source, cb, model, coords, warp)
    local veh = UQCore.Functions.CreateAutomobile(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

--UQCore.Functions.CreateCallback('UQCore:HasItem', function(source, cb, items, amount)
-- https://github.com/qbcore-framework/qb-inventory/blob/e4ef156d93dd1727234d388c3f25110c350b3bcf/server/main.lua#L2066
--end)
