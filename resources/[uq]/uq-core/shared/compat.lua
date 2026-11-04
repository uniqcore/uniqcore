--[[
    UniqCore legacy event bridge (QBCore compatibility)

    Third-party scripts written for QBCore listen to and trigger "QBCore:*" events.
    UniqCore uses "UQCore:*". This file bridges both directions:

    * Emit  : when uq-core (or a resource that includes this file) triggers a
              "UQCore:*" event, the matching "QBCore:*" event is triggered too.
    * Handle: events that uq-core itself handles (the DUAL list below) are also
              registered under their "QBCore:*" name, so old scripts can call into the core.

    Include it in another resource (mirror-only) with:
        shared_script '@uq-core/shared/compat.lua'

    To disable the bridge, remove this file from the shared_scripts of uq-core.
]]

local NEW, OLD = 'UQCore:', 'QBCore:'
local IS_CORE = GetCurrentResourceName() == 'uq-core'

-- Events handled by uq-core. They are registered under both names and are NOT mirrored on emit
-- (mirroring them would run the core handler twice).
local DUAL = {
    ['UQCore:CallCommand'] = true,
    ['UQCore:Client:OnPlayerLoaded'] = true,
    ['UQCore:Client:OnPlayerUnload'] = true,
    ['UQCore:Client:OnPlayerUpdated'] = true,
    ['UQCore:Client:OnSharedUpdate'] = true,
    ['UQCore:Client:OnSharedUpdateMultiple'] = true,
    ['UQCore:Client:PvpHasToggled'] = true,
    ['UQCore:Client:SharedUpdate'] = true,
    ['UQCore:Client:TriggerCallback'] = true,
    ['UQCore:Client:TriggerClientCallback'] = true,
    ['UQCore:Client:VehicleInfo'] = true,
    ['UQCore:Command:DeleteVehicle'] = true,
    ['UQCore:Command:GoToMarker'] = true,
    ['UQCore:Command:ShowMe3D'] = true,
    ['UQCore:Command:SpawnVehicle'] = true,
    ['UQCore:Command:TeleportToCoords'] = true,
    ['UQCore:Command:TeleportToPlayer'] = true,
    ['UQCore:DebugSomething'] = true,
    ['UQCore:Notify'] = true,
    ['UQCore:Server:CloseServer'] = true,
    ['UQCore:Server:OnPlayerUpdated'] = true,
    ['UQCore:Server:OpenServer'] = true,
    ['UQCore:Server:TriggerCallback'] = true,
    ['UQCore:Server:TriggerClientCallback'] = true,
    ['UQCore:ToggleDuty'] = true,
    ['UQCore:UpdatePlayer'] = true,
}

local function toLegacy(name)
    if type(name) == 'string' and name:sub(1, #NEW) == NEW then
        return OLD .. name:sub(#NEW + 1)
    end
end

local _AddEventHandler = AddEventHandler
local _RegisterNetEvent = RegisterNetEvent
local _TriggerEvent = TriggerEvent
local seen = setmetatable({}, { __mode = 'k' })

local function alias(name, fn)
    if not IS_CORE or not DUAL[name] or type(fn) ~= 'function' then return end
    local old = toLegacy(name)
    seen[fn] = seen[fn] or {}
    if seen[fn][old] then return end
    seen[fn][old] = true
    _AddEventHandler(old, fn)
end

if IS_CORE then
    function RegisterNetEvent(name, fn)
        if DUAL[name] then _RegisterNetEvent(toLegacy(name)) end
        local handler = _RegisterNetEvent(name, fn)
        alias(name, fn)
        return handler
    end

    function AddEventHandler(name, fn)
        local handler = _AddEventHandler(name, fn)
        alias(name, fn)
        return handler
    end

    if RegisterServerEvent then RegisterServerEvent = RegisterNetEvent end
end

function TriggerEvent(name, ...)
    local ret = _TriggerEvent(name, ...)
    if not DUAL[name] then
        local old = toLegacy(name)
        if old then _TriggerEvent(old, ...) end
    end
    return ret
end

if IsDuplicityVersion() then
    local _TriggerClientEvent = TriggerClientEvent
    function TriggerClientEvent(name, target, ...)
        local ret = _TriggerClientEvent(name, target, ...)
        if not DUAL[name] then
            local old = toLegacy(name)
            if old then _TriggerClientEvent(old, target, ...) end
        end
        return ret
    end
end
