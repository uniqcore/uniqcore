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
    if type(name) ~= 'string' then return end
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
    if type(name) ~= 'string' or not UQCore.ServerCallbacks[name] then return end

    local src = source

    UQCore.ServerCallbacks[name](src, function(...)
        TriggerClientEvent('UQCore:Client:TriggerCallback', src, name, ...)
    end, ...)
end)

-- Player

-- Kept as a no-op so legacy scripts that still trigger it do not error; needs are now ticked on the server.
RegisterNetEvent('UQCore:UpdatePlayer', function() end)

CreateThread(function()
    while true do
        Wait(UQCore.Config.UpdateInterval * 60000)
        local ids = {}
        for src in pairs(UQCore.Players) do
            ids[#ids + 1] = src
        end
        for i = 1, #ids do
            local src = ids[i]
            local Player = UQCore.Players[src]
            if Player then
                local metadata = Player.PlayerData.metadata
                local newHunger = math.max((metadata['hunger'] or 100) - UQCore.Config.Player.HungerRate, 0)
                local newThirst = math.max((metadata['thirst'] or 100) - UQCore.Config.Player.ThirstRate, 0)
                metadata['hunger'] = newHunger
                metadata['thirst'] = newThirst
                Player.Functions.UpdateClient('metadata', metadata)
                TriggerClientEvent('hud:client:UpdateNeeds', src, newHunger, newThirst)
                Player.Functions.Save()
                Wait(50)
            end
        end
    end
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
local function forwardVehicleInfo(src, eventName, veh, seat, modelName)
    if type(veh) ~= 'number' or type(seat) ~= 'number' or type(modelName) ~= 'string' then return end
    TriggerClientEvent('UQCore:Client:VehicleInfo', src, {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = eventName
    })
end

RegisterServerEvent('baseevents:enteringVehicle', function(veh, seat, modelName)
    forwardVehicleInfo(source, 'Entering', veh, seat, modelName)
end)

RegisterServerEvent('baseevents:enteredVehicle', function(veh, seat, modelName)
    forwardVehicleInfo(source, 'Entered', veh, seat, modelName)
end)

RegisterServerEvent('baseevents:enteringAborted', function()
    TriggerClientEvent('UQCore:Client:AbortVehicleEntering', source)
end)

RegisterServerEvent('baseevents:leftVehicle', function(veh, seat, modelName)
    forwardVehicleInfo(source, 'Left', veh, seat, modelName)
end)

-- Non-Chat Command Calling (ex: uq-adminmenu)

RegisterNetEvent('UQCore:CallCommand', function(command, args)
    local src = source
    if type(command) ~= 'string' or not UQCore.Commands.List[command] then return end
    if type(args) ~= 'table' then args = {} end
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

-- Vehicle spawn guard: model blacklist, distance check, rate limit. Configured in config.lua (UQCore.Config.VehicleSpawn)
local spawnBlacklist = {}
local spawnState = {}

local function toHash(model)
    if type(model) == 'string' then model = joaat(model) end
    if type(model) ~= 'number' then return nil end
    local int = math.tointeger(model)
    if not int then return nil end
    return int & 0xFFFFFFFF
end

for _, name in pairs((UQCore.Config.VehicleSpawn and UQCore.Config.VehicleSpawn.Blacklist) or {}) do
    spawnBlacklist[toHash(name)] = true
end

local function validCoords(c)
    local t = type(c)
    if t == 'vector3' or t == 'vector4' then return true end
    return t == 'table' and type(c.x) == 'number' and type(c.y) == 'number' and type(c.z) == 'number'
end

local function vehicleSpawnAllowed(src, model, coords, checkDistance)
    local cfg = UQCore.Config.VehicleSpawn
    if not cfg or not cfg.Enabled then return false end
    local hash = toHash(model)
    if not hash then return false end
    if coords ~= nil and not validCoords(coords) then return false end
    if not UQCore.Players[src] then return false end

    local bypass = UQCore.Functions.HasPermission(src, cfg.BypassPermission)
    if not bypass and spawnBlacklist[hash] then return false end

    local now = GetGameTimer()
    local state = spawnState[src]
    if not state then
        state = { last = 0, windowStart = now, count = 0 }
        spawnState[src] = state
    end
    if not bypass then
        if now - state.last < cfg.Cooldown then return false end
        if now - state.windowStart > 60000 then
            state.windowStart = now
            state.count = 0
        end
        if state.count >= cfg.MaxPerMinute then return false end
    end

    if checkDistance and coords ~= nil and not bypass then
        local ped = GetPlayerPed(src)
        if ped == 0 then return false end
        local p = GetEntityCoords(ped)
        local dx, dy, dz = coords.x - p.x, coords.y - p.y, coords.z - p.z
        if (dx * dx + dy * dy + dz * dz) > (cfg.MaxDistance * cfg.MaxDistance) then return false end
    end

    state.last = now
    state.count = state.count + 1
    return true
end

AddEventHandler('playerDropped', function()
    spawnState[source] = nil
end)

-- Use this for player vehicle spawning
-- Vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
UQCore.Functions.CreateCallback('UQCore:Server:SpawnVehicle', function(source, cb, model, coords, warp)
    if not vehicleSpawnAllowed(source, model, coords, true) then return cb(nil) end
    local veh = UQCore.Functions.SpawnVehicle(source, model, coords, warp == true)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

-- Use this for long distance vehicle spawning
-- vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
UQCore.Functions.CreateCallback('UQCore:Server:CreateVehicle', function(source, cb, model, coords, warp)
    if not vehicleSpawnAllowed(source, model, coords, false) then return cb(nil) end
    local veh = UQCore.Functions.CreateAutomobile(source, model, coords, warp == true)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

--UQCore.Functions.CreateCallback('UQCore:HasItem', function(source, cb, items, amount)
-- https://github.com/qbcore-framework/qb-inventory/blob/e4ef156d93dd1727234d388c3f25110c350b3bcf/server/main.lua#L2066
--end)
