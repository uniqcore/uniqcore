--[[
    qbx_core -> UniqCore bridge (client)

    Qbox client exports on top of uq-core. Qbox's own events (qbx_core:client:onGroupUpdate,
    qbx_core:client:onSetMetaData, qbx_core:client:playerLoggedOut) are sent by the server
    side of this bridge. `modules/playerdata.lua` (QBX.PlayerData) works through
    GetPlayerData() and the QBCore:Player:SetPlayerData event that uq-core mirrors.
]]

local uq = exports['uq-core']
local B = UQBridge

local groupCache = {}
local function getJobs()
    if not groupCache.jobs then groupCache.jobs = B.convertGroups(uq:GetShared('Jobs')) end
    return groupCache.jobs
end

local function getGangs()
    if not groupCache.gangs then groupCache.gangs = B.convertGroups(uq:GetShared('Gangs')) end
    return groupCache.gangs
end

-- shared tables changed (job / gang added, removed or updated)
RegisterNetEvent('UQCore:Client:OnSharedUpdate', function() groupCache = {} end)
RegisterNetEvent('UQCore:Client:OnSharedUpdateMultiple', function() groupCache = {} end)
RegisterNetEvent('UQCore:Client:SharedUpdate', function() groupCache = {} end)

local function GetPlayerData()
    return B.enrich(uq:GetPlayerData())
end

exports('GetPlayerData', GetPlayerData)

exports('HasPrimaryGroup', function(filter)
    return B.hasPlayerGotGroup(filter, GetPlayerData(), true)
end)

exports('HasGroup', function(filter)
    return B.hasPlayerGotGroup(filter, GetPlayerData())
end)

exports('GetGroups', function()
    local pd = GetPlayerData()
    return pd and B.getGroups(pd) or {}
end)

exports('GetJobs', getJobs)
exports('GetGangs', getGangs)
exports('GetJob', function(name) return getJobs()[name] end)
exports('GetGang', function(name) return getGangs()[name] end)

--- Qbox Notify(text, type, duration, subTitle, position, style, icon, iconColor)
exports('Notify', function(text, notifyType, duration, subTitle, _, _, icon)
    local message
    if type(text) == 'table' then
        local title, description = text.title, text.description or text.text
        message = (title and description) and ('%s: %s'):format(title, description) or (description or title)
    elseif subTitle then
        message = ('%s: %s'):format(text, subTitle)
    else
        message = text
    end
    local types = { success = 'success', error = 'error', primary = 'primary' }
    uq:Notify(message, types[notifyType] or 'primary', duration, icon)
end)

exports('GetVehiclesByName', function(key) return uq:GetShared('Vehicles', key) end)
exports('GetVehiclesByHash', function(key) return uq:GetShared('VehicleHashes', key) end)
exports('GetVehiclesByCategory', function()
    local out = {}
    for _, vehicle in pairs(uq:GetShared('Vehicles') or {}) do
        local category = vehicle.category
        if category then
            out[category] = out[category] or {}
            out[category][#out[category] + 1] = vehicle
        end
    end
    return out
end)
exports('GetWeapons', function(key) return uq:GetShared('Weapons', key) end)
exports('GetLocations', function() return uq:GetShared('Locations') end)

-- Used by modules/utils.lua (qbx.spawnVehicle) to apply vehicle properties on the owner's client
RegisterNetEvent('qbx_core:client:setVehicleProperties', function(netId, props)
    if not props then return end
    local timeout = GetGameTimer() + 10000
    local vehicle = NetworkGetEntityFromNetworkId(netId)
    while true do
        if vehicle ~= 0 and NetworkGetEntityOwner(vehicle) == cache.playerId then
            if lib.setVehicleProperties(vehicle, props) then return end
        end
        if GetGameTimer() > timeout then return end
        Wait(100)
        vehicle = NetworkGetEntityFromNetworkId(netId)
    end
end)
