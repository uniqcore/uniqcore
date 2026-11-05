--[[
    es_extended -> UniqCore bridge (client)

    ESX client API: ESX.GetPlayerData, notifications, server callbacks, ESX.Game, ESX.Streaming,
    ESX.UI.Menu and the esx:* client events. The server side of the bridge sends the events.
]]

local uq = exports['uq-core']

local PlayerData, PlayerLoaded = {}, false

-- ───────────────────────────── player data ──────────────────────────────────

function ESX.GetPlayerData() return PlayerData end
function ESX.IsPlayerLoaded() return PlayerLoaded end

function ESX.SetPlayerData(key, val)
    local current = PlayerData[key]
    PlayerData[key] = val
    TriggerEvent('esx:setPlayerData', key, val, current)
end

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    PlayerData = xPlayer or {}
    PlayerLoaded = true
end)

RegisterNetEvent('esx:onPlayerLogout', function()
    PlayerData, PlayerLoaded = {}, false
end)

RegisterNetEvent('esx:setPlayerData', function(key, val)
    PlayerData[key] = val
end)

RegisterNetEvent('esx:setJob', function(job)
    PlayerData.job = job
end)

RegisterNetEvent('esx:setAccountMoney', function(account)
    for i = 1, #(PlayerData.accounts or {}) do
        if PlayerData.accounts[i].name == account.name then
            PlayerData.accounts[i] = account
            if account.name == 'money' then PlayerData.money = account.money end
            break
        end
    end
end)

local function setItemCount(name, count)
    for i = 1, #(PlayerData.inventory or {}) do
        if PlayerData.inventory[i].name == name then
            PlayerData.inventory[i].count = count
            return
        end
    end
    PlayerData.inventory = PlayerData.inventory or {}
    PlayerData.inventory[#PlayerData.inventory + 1] = { name = name, count = count, label = name }
end

RegisterNetEvent('esx:addInventoryItem', function(name, count) setItemCount(name, count) end)
RegisterNetEvent('esx:removeInventoryItem', function(name, count) setItemCount(name, count) end)

-- ───────────────────────────── notifications / UI ───────────────────────────

local notifyTypes = { info = 'primary', primary = 'primary', success = 'success', error = 'error', warning = 'warning' }

function ESX.ShowNotification(message, notifyType, length)
    uq:Notify(tostring(message), notifyTypes[notifyType or 'info'] or 'primary', length or 5000)
end

function ESX.ShowAdvancedNotification(sender, subject, msg, textureDict, iconType, flash, saveToBrief, hudColorIndex)
    if saveToBrief == nil then saveToBrief = true end
    AddTextEntry('esxAdvancedNotification', msg)
    BeginTextCommandThefeedPost('esxAdvancedNotification')
    if hudColorIndex then ThefeedSetNextPostBackgroundColor(hudColorIndex) end
    EndTextCommandThefeedPostMessagetext(textureDict, textureDict, false, iconType, sender, subject)
    EndTextCommandThefeedPostTicker(flash or false, saveToBrief)
end

function ESX.ShowHelpNotification(msg, thisFrame, beep, duration)
    AddTextEntry('esxHelpNotification', msg)
    if thisFrame then
        DisplayHelpTextThisFrame('esxHelpNotification', false)
    else
        if beep == nil then beep = true end
        BeginTextCommandDisplayHelp('esxHelpNotification')
        EndTextCommandDisplayHelp(0, false, beep, duration or -1)
    end
end

function ESX.ShowFloatingHelpNotification(msg, coords)
    AddTextEntry('esxFloatingHelpNotification', msg)
    SetFloatingHelpTextWorldPosition(1, coords.x, coords.y, coords.z)
    SetFloatingHelpTextStyle(1, 1, 2, -1, 3, 0)
    BeginTextCommandDisplayHelp('esxFloatingHelpNotification')
    EndTextCommandDisplayHelp(2, false, false, -1)
end

function ESX.TextUI(message)
    uq:DrawText(message, 'left')
end

function ESX.HideUI()
    uq:HideText()
end

RegisterNetEvent('esx:showNotification', function(...) ESX.ShowNotification(...) end)
RegisterNetEvent('esx:showAdvancedNotification', function(...) ESX.ShowAdvancedNotification(...) end)
RegisterNetEvent('esx:showHelpNotification', function(...) ESX.ShowHelpNotification(...) end)

-- ───────────────────────────── callbacks ────────────────────────────────────

local serverRequests, requestId = {}, 0

function ESX.TriggerServerCallback(name, cb, ...)
    serverRequests[requestId] = cb
    TriggerServerEvent('esx:triggerServerCallback', name, requestId, GetInvokingResource() or 'unknown', ...)
    requestId = requestId < 65535 and requestId + 1 or 0
end

RegisterNetEvent('esx:serverCallback', function(id, invoker, ...)
    local cb = serverRequests[id]
    if not cb then
        return print(('^3[es_extended]^7 server callback %s (invoked by %s) has no handler'):format(tostring(id), tostring(invoker)))
    end
    serverRequests[id] = nil
    cb(...)
end)

local clientCallbacks = {}

function ESX.RegisterClientCallback(name, cb)
    clientCallbacks[name] = cb
end

function ESX.DoesClientCallbackExist(name)
    return clientCallbacks[name] ~= nil
end

RegisterNetEvent('esx:triggerClientCallback', function(name, id, invoker, ...)
    if not clientCallbacks[name] then
        return print(('^3[es_extended]^7 client callback "%s" does not exist (invoked by %s)'):format(tostring(name), tostring(invoker)))
    end
    clientCallbacks[name](function(...)
        TriggerServerEvent('esx:clientCallback', id, invoker, ...)
    end, ...)
end)

-- ───────────────────────────── streaming ────────────────────────────────────

ESX.Streaming = {}

local function waitFor(has, timeoutMs)
    local deadline = GetGameTimer() + (timeoutMs or 10000)
    while not has() do
        if GetGameTimer() > deadline then return false end
        Wait(0)
    end
    return true
end

function ESX.Streaming.RequestModel(modelHash, cb)
    modelHash = type(modelHash) == 'number' and modelHash or joaat(modelHash)
    if not IsModelInCdimage(modelHash) then return false end
    RequestModel(modelHash)
    local ok = waitFor(function() return HasModelLoaded(modelHash) end)
    if ok and cb then cb() end
    return ok
end

function ESX.Streaming.RequestStreamedTextureDict(textureDict, cb)
    RequestStreamedTextureDict(textureDict)
    local ok = waitFor(function() return HasStreamedTextureDictLoaded(textureDict) end)
    if ok and cb then cb() end
    return ok
end

function ESX.Streaming.RequestNamedPtfxAsset(assetName, cb)
    RequestNamedPtfxAsset(assetName)
    local ok = waitFor(function() return HasNamedPtfxAssetLoaded(assetName) end)
    if ok and cb then cb() end
    return ok
end

function ESX.Streaming.RequestAnimSet(animSet, cb)
    RequestAnimSet(animSet)
    local ok = waitFor(function() return HasAnimSetLoaded(animSet) end)
    if ok and cb then cb() end
    return ok
end

function ESX.Streaming.RequestAnimDict(animDict, cb)
    RequestAnimDict(animDict)
    local ok = waitFor(function() return HasAnimDictLoaded(animDict) end)
    if ok and cb then cb() end
    return ok
end

function ESX.Streaming.RequestWeaponAsset(weaponHash, cb)
    RequestWeaponAsset(weaponHash)
    local ok = waitFor(function() return HasWeaponAssetLoaded(weaponHash) end)
    if ok and cb then cb() end
    return ok
end

-- ───────────────────────────── game helpers ─────────────────────────────────

ESX.Game = { Utils = {} }

local function toVector3(coords)
    if coords == nil then return GetEntityCoords(PlayerPedId()) end
    if type(coords) == 'vector3' or type(coords) == 'vector4' then return vector3(coords.x, coords.y, coords.z) end
    return vector3(coords.x, coords.y, coords.z)
end

function ESX.Game.Teleport(entity, coords, cb)
    local heading = type(coords) == 'vector4' and coords.w or coords.heading or coords.w
    local at = toVector3(coords)
    if DoesEntityExist(entity) then
        RequestCollisionAtCoord(at.x, at.y, at.z)
        waitFor(function() return HasCollisionLoadedAroundEntity(entity) end, 5000)
        SetEntityCoords(entity, at.x, at.y, at.z, false, false, false, false)
        if heading then SetEntityHeading(entity, heading) end
    end
    if cb then cb() end
end

RegisterNetEvent('esx:teleport', function(coords)
    ESX.Game.Teleport(PlayerPedId(), coords)
end)

function ESX.Game.GetPedMugshot(ped, transparent)
    if not DoesEntityExist(ped) then return end
    local mugshot = transparent and RegisterPedheadshotTransparent(ped) or RegisterPedheadshot(ped)
    waitFor(function() return IsPedheadshotReady(mugshot) end, 5000)
    return mugshot, GetPedheadshotTxdString(mugshot)
end

function ESX.Game.SpawnObject(object, coords, cb, networked)
    local model = type(object) == 'number' and object or joaat(object)
    local at = toVector3(coords)
    if networked == nil then networked = true end
    CreateThread(function()
        ESX.Streaming.RequestModel(model)
        local obj = CreateObject(model, at.x, at.y, at.z, networked, false, true)
        if cb then cb(obj) end
    end)
end

function ESX.Game.SpawnLocalObject(object, coords, cb)
    ESX.Game.SpawnObject(object, coords, cb, false)
end

function ESX.Game.DeleteVehicle(vehicle)
    SetEntityAsMissionEntity(vehicle, true, true)
    DeleteVehicle(vehicle)
end

function ESX.Game.DeleteObject(object)
    SetEntityAsMissionEntity(object, false, true)
    DeleteObject(object)
end

function ESX.Game.SpawnVehicle(vehicleModel, coords, heading, cb, networked)
    local model = type(vehicleModel) == 'number' and vehicleModel or joaat(vehicleModel)
    local at = toVector3(coords)
    if networked == nil then networked = true end
    CreateThread(function()
        if not ESX.Streaming.RequestModel(model) then
            if cb then cb(nil) end
            return
        end
        local vehicle = CreateVehicle(model, at.x, at.y, at.z, heading or 0.0, networked, true)
        if networked then
            local id = NetworkGetNetworkIdFromEntity(vehicle)
            SetNetworkIdCanMigrate(id, true)
            SetEntityAsMissionEntity(vehicle, true, true)
        end
        SetVehicleHasBeenOwnedByPlayer(vehicle, true)
        SetVehicleNeedsToBeHotwired(vehicle, false)
        SetModelAsNoLongerNeeded(model)
        SetVehRadioStation(vehicle, 'OFF')
        RequestCollisionAtCoord(at.x, at.y, at.z)
        waitFor(function() return HasCollisionLoadedAroundEntity(vehicle) end, 5000)
        if cb then cb(vehicle) end
    end)
end

function ESX.Game.SpawnLocalVehicle(vehicleModel, coords, heading, cb)
    ESX.Game.SpawnVehicle(vehicleModel, coords, heading, cb, false)
end

function ESX.Game.IsVehicleEmpty(vehicle)
    return GetVehicleNumberOfPassengers(vehicle) == 0 and IsVehicleSeatFree(vehicle, -1)
end

function ESX.Game.GetObjects() return GetGamePool('CObject') end
function ESX.Game.GetPeds(onlyOtherPeds)
    local out, me = {}, PlayerPedId()
    for _, ped in ipairs(GetGamePool('CPed')) do
        if not (onlyOtherPeds and ped == me) then out[#out + 1] = ped end
    end
    return out
end
function ESX.Game.GetVehicles() return GetGamePool('CVehicle') end

function ESX.Game.GetPlayers(onlyOtherPlayers, returnKeyValue, returnPeds)
    local out, me = {}, PlayerId()
    for _, player in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(player)
        if DoesEntityExist(ped) and ((onlyOtherPlayers and player ~= me) or not onlyOtherPlayers) then
            if returnKeyValue then
                out[player] = ped
            else
                out[#out + 1] = returnPeds and ped or player
            end
        end
    end
    return out
end

function ESX.Game.GetClosestEntity(entities, isPlayerEntities, coords, modelFilter)
    local closest, closestDistance, filter = -1, -1, nil
    local at = toVector3(coords)
    if modelFilter then
        filter = {}
        for _, model in ipairs(modelFilter) do filter[model] = true end
    end
    for k, entity in pairs(entities) do
        if not filter or filter[GetEntityModel(entity)] then
            local distance = #(at - GetEntityCoords(entity))
            if closestDistance == -1 or distance < closestDistance then
                closest = isPlayerEntities and k or entity
                closestDistance = distance
            end
        end
    end
    return closest, closestDistance
end

function ESX.Game.GetClosestObject(coords, modelFilter)
    return ESX.Game.GetClosestEntity(ESX.Game.GetObjects(), false, coords, modelFilter)
end

function ESX.Game.GetClosestPed(coords, modelFilter)
    return ESX.Game.GetClosestEntity(ESX.Game.GetPeds(true), false, coords, modelFilter)
end

function ESX.Game.GetClosestPlayer(coords)
    return ESX.Game.GetClosestEntity(ESX.Game.GetPlayers(true, true), true, coords, nil)
end

function ESX.Game.GetClosestVehicle(coords, modelFilter)
    return ESX.Game.GetClosestEntity(ESX.Game.GetVehicles(), false, coords, modelFilter)
end

local function entitiesInArea(entities, isPlayerEntities, coords, maxDistance)
    local out, at = {}, toVector3(coords)
    for k, entity in pairs(entities) do
        if #(at - GetEntityCoords(entity)) <= maxDistance then
            out[#out + 1] = isPlayerEntities and k or entity
        end
    end
    return out
end

function ESX.Game.GetPlayersInArea(coords, maxDistance)
    return entitiesInArea(ESX.Game.GetPlayers(true, true), true, coords, maxDistance)
end

function ESX.Game.GetVehiclesInArea(coords, maxDistance)
    return entitiesInArea(ESX.Game.GetVehicles(), false, coords, maxDistance)
end

function ESX.Game.GetObjectsInArea(coords, maxDistance)
    return entitiesInArea(ESX.Game.GetObjects(), false, coords, maxDistance)
end

function ESX.Game.GetPedsInArea(coords, maxDistance)
    return entitiesInArea(ESX.Game.GetPeds(true), false, coords, maxDistance)
end

function ESX.Game.IsSpawnPointClear(coords, maxDistance)
    return #ESX.Game.GetVehiclesInArea(coords, maxDistance) == 0
end

function ESX.Game.GetVehicleInDirection()
    local ped = PlayerPedId()
    local from = GetEntityCoords(ped)
    local to = GetOffsetFromEntityInWorldCoords(ped, 0.0, 5.0, 0.0)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 10, ped, 0)
    local _, hit, _, _, entity = GetShapeTestResult(ray)
    if hit == 1 and GetEntityType(entity) == 2 then return entity end
    return nil
end

function ESX.Game.DoesVehicleHaveExtras(vehicle)
    for id = 0, 12 do
        if DoesExtraExist(vehicle, id) then return true end
    end
    return false
end

local uqFunctions
local function coreFunctions()
    if not uqFunctions then uqFunctions = uq:GetCoreObject({ 'Functions' }).Functions end
    return uqFunctions
end

-- ESX and QBCore use the same property names, uq-core's implementation is used
function ESX.Game.GetVehicleProperties(vehicle)
    if not DoesEntityExist(vehicle) then return nil end
    return coreFunctions().GetVehicleProperties(vehicle)
end

function ESX.Game.SetVehicleProperties(vehicle, props)
    if not DoesEntityExist(vehicle) or not props then return end
    return coreFunctions().SetVehicleProperties(vehicle, props)
end

-- sent by ESX.OneSync.SpawnVehicle on the server
RegisterNetEvent('esx:setVehicleProperties', function(netId, props)
    local deadline = GetGameTimer() + 10000
    while GetGameTimer() < deadline do
        if NetworkDoesEntityExistWithNetworkId(netId) then
            local vehicle = NetworkGetEntityFromNetworkId(netId)
            if DoesEntityExist(vehicle) and NetworkGetEntityOwner(vehicle) == PlayerId() then
                ESX.Game.SetVehicleProperties(vehicle, props)
                return
            end
        end
        Wait(100)
    end
end)

function ESX.Game.Utils.DrawText3D(coords, text, size, font)
    local at = toVector3(coords)
    local camCoords = GetFinalRenderedCamCoord()
    local distance = #(at - camCoords)
    size = size or 1
    font = font or 4
    local scale = (size / distance) * 2
    scale = scale * (1 / GetGameplayCamFov()) * 100
    SetTextScale(0.0 * scale, 0.55 * scale)
    SetTextFont(font)
    SetTextProportional(true)
    SetTextColour(255, 255, 255, 215)
    SetTextDropShadow(0, 0, 0, 0, 255)
    SetTextEdge(2, 0, 0, 0, 150)
    SetTextDropShadow()
    SetTextOutline()
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(at.x, at.y, at.z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

-- ───────────────────────────── UI.Menu registry ─────────────────────────────
-- The menu itself is drawn by esx_menu_default / esx_menu_dialog / esx_menu_list, which call
-- ESX.UI.Menu.RegisterType(...). Same registry as ESX.

ESX.UI = { Menu = { RegisteredTypes = {}, Opened = {} }, HUD = {} }

function ESX.UI.Menu.RegisterType(menuType, open, close)
    ESX.UI.Menu.RegisteredTypes[menuType] = { open = open, close = close }
end

function ESX.UI.Menu.Open(menuType, namespace, name, data, submit, cancel, change, close)
    local menu = {}
    menu.type = menuType
    menu.namespace = namespace
    menu.name = name
    menu.data = data
    menu.submit = submit
    menu.cancel = cancel
    menu.change = change

    menu.close = function()
        local registered = ESX.UI.Menu.RegisteredTypes[menuType]
        if registered then registered.close(namespace, name) end
        for i = #ESX.UI.Menu.Opened, 1, -1 do
            local opened = ESX.UI.Menu.Opened[i]
            if opened and opened.type == menuType and opened.namespace == namespace and opened.name == name then
                table.remove(ESX.UI.Menu.Opened, i)
            end
        end
        if close then close() end
    end

    menu.update = function(query, newData)
        for i = 1, #menu.data.elements do
            local match = true
            for k, v in pairs(query) do
                if menu.data.elements[i][k] ~= v then match = false end
            end
            if match then
                for k, v in pairs(newData) do menu.data.elements[i][k] = v end
            end
        end
    end

    menu.refresh = function()
        local registered = ESX.UI.Menu.RegisteredTypes[menuType]
        if registered then registered.open(namespace, name, menu.data) end
    end

    menu.setElement = function(i, key, val) menu.data.elements[i][key] = val end
    menu.setElements = function(newElements) menu.data.elements = newElements end
    menu.setTitle = function(val) menu.data.title = val end
    menu.removeElement = function(query)
        for i = #menu.data.elements, 1, -1 do
            local match = true
            for k, v in pairs(query) do
                if menu.data.elements[i][k] ~= v then match = false end
            end
            if match then table.remove(menu.data.elements, i) end
        end
    end

    ESX.UI.Menu.Opened[#ESX.UI.Menu.Opened + 1] = { type = menuType, namespace = namespace, name = name, menu = menu }

    local registered = ESX.UI.Menu.RegisteredTypes[menuType]
    if registered then registered.open(namespace, name, data) end
    return menu
end

function ESX.UI.Menu.Close(menuType, namespace, name)
    for i = 1, #ESX.UI.Menu.Opened do
        local opened = ESX.UI.Menu.Opened[i]
        if opened and opened.type == menuType and opened.namespace == namespace and opened.name == name then
            opened.menu.close()
            return
        end
    end
end

function ESX.UI.Menu.CloseAll()
    for i = #ESX.UI.Menu.Opened, 1, -1 do
        local opened = ESX.UI.Menu.Opened[i]
        if opened then opened.menu.close() end
    end
end

function ESX.UI.Menu.GetOpened(menuType, namespace, name)
    for i = 1, #ESX.UI.Menu.Opened do
        local opened = ESX.UI.Menu.Opened[i]
        if opened and opened.type == menuType and opened.namespace == namespace and opened.name == name then
            return opened.menu
        end
    end
    return nil
end

function ESX.UI.Menu.GetOpenedMenus()
    local out = {}
    for i = 1, #ESX.UI.Menu.Opened do out[#out + 1] = ESX.UI.Menu.Opened[i].menu end
    return out
end

function ESX.UI.Menu.IsOpen(menuType, namespace, name)
    return ESX.UI.Menu.GetOpened(menuType, namespace, name) ~= nil
end

-- ───────────────────────────── spawn / death events ─────────────────────────

AddEventHandler('playerSpawned', function()
    if PlayerLoaded then TriggerEvent('esx:onPlayerSpawn') end
end)

RegisterNetEvent('esx:playerLoaded', function()
    TriggerEvent('esx:onPlayerSpawn')
end)

local isDead = false

AddEventHandler('gameEventTriggered', function(event, args)
    if event ~= 'CEventNetworkEntityDamage' or not PlayerLoaded then return end
    local victim, attacker = args[1], args[2]
    local ped = PlayerPedId()
    if victim ~= ped or isDead or not IsPedDeadOrDying(victim, true) then return end

    isDead = true
    local killedByPlayer = IsPedAPlayer(attacker)
    local killerPlayer = killedByPlayer and NetworkGetPlayerIndexFromPed(attacker) or nil
    local data = {
        victimCoords = GetEntityCoords(ped),
        killedByPlayer = killedByPlayer,
        killerServerId = killerPlayer and GetPlayerServerId(killerPlayer) or nil,
        deathCause = GetPedCauseOfDeath(ped),
    }
    TriggerEvent('esx:onPlayerDeath', data)
    TriggerServerEvent('uq_esx:onPlayerDeath', data)
end)

CreateThread(function()
    while true do
        Wait(1000)
        if isDead and not IsEntityDead(PlayerPedId()) then isDead = false end
    end
end)
