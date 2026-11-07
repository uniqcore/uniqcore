local active = false
local cancelRequested = false

local CONTROLS = {
    disableMovement    = { 30, 31, 21, 36, 22 },
    disableCarMovement = { 63, 64, 71, 72, 75 },
    disableMouse       = { 1, 2, 106 },
    disableCombat      = { 24, 25, 37, 47, 58, 140, 141, 142, 257, 263, 264 },
}

local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return true
end

local function loadModel(model)
    local hash = type(model) == 'string' and joaat(model) or model
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > timeout then return nil end
        Wait(10)
    end
    return hash
end

local function vec(t, d)
    if not t then return d end
    return { x = t.x or 0.0, y = t.y or 0.0, z = t.z or 0.0 }
end

local function attachProp(p)
    if not p or not p.model then return nil end
    local ped = PlayerPedId()
    local hash = loadModel(p.model)
    if not hash then return nil end
    local c = GetEntityCoords(ped)
    local obj = CreateObject(hash, c.x, c.y, c.z, true, true, false)
    local pos, rot = vec(p.coords, { x = 0.0, y = 0.0, z = 0.0 }), vec(p.rotation, { x = 0.0, y = 0.0, z = 0.0 })
    AttachEntityToEntity(obj, ped, GetPedBoneIndex(ped, p.bone or 60309),
        pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(hash)
    return obj
end

local function run(action)
    local ped = PlayerPedId()
    if active then return true end -- cancelled=true gibi davranir
    if not action.useWhileDead and IsEntityDead(ped) then return true end

    active, cancelRequested = true, false
    local duration = math.max(100, tonumber(action.duration) or 3000)
    local disables = action.controlDisables or {}
    local anim = action.animation
    local props, animStarted = {}, nil

    if anim then
        if anim.task then
            TaskStartScenarioInPlace(ped, anim.task, 0, true)
            animStarted = 'scenario'
        elseif anim.animDict and anim.anim and loadAnimDict(anim.animDict) then
            TaskPlayAnim(ped, anim.animDict, anim.anim, 3.0, 3.0, -1, anim.flags or 49, 0, false, false, false)
            animStarted = 'anim'
        end
    end

    props[#props + 1] = attachProp(action.prop)
    props[#props + 1] = attachProp(action.propTwo)

    SendNUIMessage({
        action = 'uq-progress:start',
        data = {
            label = action.label or '',
            duration = duration,
            canCancel = action.canCancel == true,
            cancelKey = Config.CancelLabel,
            cancelText = Config.Locale.cancel,
            cancelledText = Config.Locale.cancelled,
        },
    })

    local endTime = GetGameTimer() + duration
    local cancelled = false

    while GetGameTimer() < endTime do
        Wait(0)
        for flag, list in pairs(CONTROLS) do
            if disables[flag] then
                for i = 1, #list do DisableControlAction(0, list[i], true) end
            end
        end
        if cancelRequested
            or (action.canCancel and IsControlJustPressed(0, Config.CancelKey))
            or (not action.useWhileDead and IsEntityDead(PlayerPedId())) then
            cancelled = true
            break
        end
    end

    ped = PlayerPedId()
    if animStarted == 'scenario' then
        ClearPedTasks(ped)
    elseif animStarted == 'anim' then
        StopAnimTask(ped, anim.animDict, anim.anim, 1.0)
    end
    for i = 1, #props do
        if props[i] and DoesEntityExist(props[i]) then DeleteEntity(props[i]) end
    end

    SendNUIMessage({ action = 'uq-progress:end', data = { cancelled = cancelled } })
    active, cancelRequested = false, false
    return cancelled
end

-- exports['uq-progressbar']:Progress(action, function(cancelled) end)
exports('Progress', function(action, finish)
    CreateThread(function()
        local cancelled = run(action or {})
        if finish then finish(cancelled) end
    end)
end)

exports('Cancel', function() if active then cancelRequested = true end end)
exports('IsActive', function() return active end)
exports('isDoingSomething', function() return active end) -- qb-progressbar uyumu

if Config.Debug then
    RegisterCommand('uqprogress', function(_, args)
        exports['uq-progressbar']:Progress({
            name = 'uq_test',
            label = 'Test action in progress',
            duration = tonumber(args[1]) or 5000,
            canCancel = true,
            controlDisables = { disableMovement = true, disableCarMovement = true, disableCombat = true },
        }, function(cancelled)
            print(('[uq-progressbar] test finished, cancelled=%s'):format(tostring(cancelled)))
        end)
    end, false)
end
