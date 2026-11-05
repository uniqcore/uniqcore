--[[
    es_extended -> UniqCore bridge (server)

    Provides the ESX server API (ESX.GetPlayerFromId, xPlayer methods, callbacks, commands, usable
    items, esx:* events) on top of uq-core and uq-inventory, so ESX scripts run on a UniqCore server.

    xPlayer objects are built from uq-core player data on every ESX.GetPlayerFromId call, so they are
    always current. xPlayer.identifier is the UniqCore citizenid.
]]

local uq = exports['uq-core']
local PlayerLib = uq:GetCoreObject({ 'Player' }).Player

local Variables = {}   -- [source] = values set with xPlayer.set
local LastJob = {}     -- [source] = last ESX job table (for esx:setJob)
local Loaded = {}      -- [source] = true after esx:playerLoaded
local UsableItems = {} -- [item] = callback
local ServerCallbacks = {}
local Commands = {}
local cache = {}

ESX.Jobs = {}
ESX.Items = {}
ESX.UsableItemsCallbacks = {}
ESX.ServerCallbacks = {}

-- ───────────────────────────── helpers ──────────────────────────────────────

local function warn(...) print('^3[es_extended]^7', ...) end

local function inventoryReady()
    return GetResourceState('uq-inventory') == 'started'
end

local function inv() return exports['uq-inventory'] end

local function moneyType(account) return Config.AccountMap[account] or account end

local reverseAccounts = {}
for account, mtype in pairs(Config.AccountMap) do reverseAccounts[mtype] = account end

local function sharedItems()
    if not cache.items then cache.items = uq:GetShared('Items') or {} end
    return cache.items
end

local function round(n) return ESX.Math.Round(tonumber(n) or 0) end

-- ───────────────────────────── jobs / items ─────────────────────────────────

local function gradeKey(grade)
    if grade.isboss then return 'boss' end
    return ((grade.name or ''):lower():gsub('%s+', '_'))
end

local function wipe(t) for k in pairs(t) do t[k] = nil end end

function ESX.RefreshJobs()
    wipe(ESX.Jobs)
    for name, job in pairs(uq:GetShared('Jobs') or {}) do
        local grades = {}
        for level, grade in pairs(job.grades or {}) do
            grades[tostring(level)] = {
                job_name = name,
                grade = tonumber(level) or 0,
                name = gradeKey(grade),
                label = grade.name or '',
                salary = grade.payment or 0,
                skin_male = {},
                skin_female = {},
            }
        end
        ESX.Jobs[name] = { name = name, label = job.label, whitelisted = false, grades = grades }
    end
end

local function refreshItems()
    wipe(ESX.Items)
    for name, item in pairs(sharedItems()) do
        ESX.Items[name] = {
            label = item.label,
            weight = (item.weight or 0) / Config.WeightScale,
            rare = false,
            canRemove = true,
        }
    end
end

function ESX.GetJobs() return ESX.Jobs end

function ESX.DoesJobExist(job, grade)
    job = job and tostring(job)
    if not job or not ESX.Jobs[job] then return false end
    if grade == nil then return true end
    return ESX.Jobs[job].grades[tostring(grade)] ~= nil
end

function ESX.GetItemLabel(item)
    local data = ESX.Items[item]
    return data and data.label or nil
end

function ESX.GetWeaponList()
    local list = {}
    for _, weapon in pairs(uq:GetShared('Weapons') or {}) do
        if weapon.name then
            list[#list + 1] = { name = weapon.name:upper(), label = weapon.label, components = {}, ammo = { label = weapon.ammotype } }
        end
    end
    return list
end

function ESX.GetWeapon(name)
    name = tostring(name):upper()
    for _, weapon in ipairs(ESX.GetWeaponList()) do
        if weapon.name == name then return weapon end
    end
    return nil
end

function ESX.GetWeaponLabel(name)
    local weapon = ESX.GetWeapon(name)
    return weapon and weapon.label or nil
end

-- ───────────────────────────── groups ───────────────────────────────────────

local GroupRank = { user = 0, mod = 1, admin = 2, superadmin = 3 }

local function getGroupOf(src)
    if tonumber(src) == 0 then return 'superadmin' end
    for _, group in ipairs(Config.GroupOrder) do
        local permission = Config.GroupMap[group]
        if permission and uq:HasPermission(src, permission) then return group end
    end
    return 'user'
end

local function setGroupOf(src, group)
    local current = getGroupOf(src)
    if current == group then return end
    local old = Config.GroupMap[current]
    if old then uq:RemovePermission(src, old) end
    local new = Config.GroupMap[group]
    if new then uq:AddPermission(src, new) end
end

-- ───────────────────────────── xPlayer ──────────────────────────────────────

local function toESXJob(job)
    job = job or {}
    local grade = job.grade or {}
    return {
        id = 0,
        name = job.name or 'unemployed',
        label = job.label or job.name or 'Civilian',
        whitelisted = false,
        grade = tonumber(grade.level) or 0,
        grade_name = gradeKey(grade),
        grade_label = grade.name or '',
        grade_salary = grade.payment or 0,
        skin_male = {},
        skin_female = {},
        onDuty = job.onduty,
    }
end

local function countItems(pd)
    local counts, weight, loadout = {}, 0, {}
    for _, item in pairs(pd.items or {}) do
        if item and item.name then
            weight = weight + (item.weight or 0) * (item.amount or 0)
            if item.type == 'weapon' then
                local info = type(item.info) == 'table' and item.info or {}
                loadout[#loadout + 1] = {
                    name = item.name:upper(),
                    ammo = info.ammo or 0,
                    label = item.label,
                    components = {},
                    tintIndex = 0,
                }
            else
                counts[item.name] = (counts[item.name] or 0) + (item.amount or 0)
            end
        end
    end
    return counts, weight, loadout
end

local function itemTable(name, count)
    local data = ESX.Items[name]
    if not data then return nil end
    return {
        name = name,
        count = count or 0,
        label = data.label,
        weight = data.weight,
        usable = UsableItems[name] ~= nil,
        rare = data.rare,
        canRemove = data.canRemove,
    }
end

local function identity(pd)
    local info = pd.charinfo or {}
    return {
        firstName = info.firstname or '',
        lastName = info.lastname or '',
        dateofbirth = info.birthdate or '',
        sex = tonumber(info.gender) == 1 and 'f' or 'm',
        height = info.height or 180,
    }
end

local function coordsOf(src, pd)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c and (c.x ~= 0.0 or c.y ~= 0.0) then
            return { x = c.x, y = c.y, z = c.z, heading = GetEntityHeading(ped) }
        end
    end
    local p = pd.position or {}
    return { x = p.x or 0.0, y = p.y or 0.0, z = p.z or 0.0, heading = p.w or p.heading or 0.0 }
end

local function fresh(src)
    return uq:GetPlayer(src)
end

local function liveCount(src, name)
    local raw = fresh(src)
    if not raw then return 0 end
    local counts = countItems(raw.PlayerData)
    return counts[name] or 0
end

local function buildPlayer(source)
    local src = tonumber(source)
    if not src then return nil end
    local raw = fresh(src)
    if not raw or not raw.PlayerData then return nil end
    local pd = raw.PlayerData

    Variables[src] = Variables[src] or {}
    local ident = identity(pd)
    local counts, weight, loadout = countItems(pd)

    local self = {}
    self.source = src
    self.playerId = src
    self.identifier = pd.citizenid
    self.license = pd.license
    self.name = ('%s %s'):format(ident.firstName, ident.lastName)
    self.group = getGroupOf(src)
    self.job = toESXJob(pd.job)
    self.coords = coordsOf(src, pd)
    self.maxWeight = Config.MaxWeight
    self.weight = weight / Config.WeightScale
    self.loadout = loadout
    self.metadata = (pd.metadata and pd.metadata.esx_meta) or {}

    self.accounts = {}
    for _, account in ipairs(Config.AccountOrder) do
        self.accounts[#self.accounts + 1] = {
            name = account,
            money = (pd.money and pd.money[moneyType(account)]) or 0,
            label = Config.Accounts[account],
        }
    end

    self.inventory = {}
    for name, count in pairs(counts) do
        local entry = itemTable(name, count)
        if entry and count > 0 then self.inventory[#self.inventory + 1] = entry end
    end
    table.sort(self.inventory, function(a, b) return a.name < b.name end)

    self.variables = {}
    for k, v in pairs(ident) do self.variables[k] = v end
    for k, v in pairs(Variables[src]) do self.variables[k] = v end

    -- general ----------------------------------------------------------------
    self.getIdentifier = function() return pd.citizenid end
    self.getName = function() return self.name end
    self.setName = function(newName) self.name = newName end
    self.getGroup = function() return getGroupOf(src) end
    self.setGroup = function(newGroup) setGroupOf(src, newGroup) end
    self.kick = function(reason) DropPlayer(src, reason or 'Kicked') end
    self.triggerEvent = function(eventName, ...) TriggerClientEvent(eventName, src, ...) end
    self.save = function() PlayerLib.Save(src) end
    self.isAdmin = function() return GroupRank[getGroupOf(src)] >= GroupRank.admin end
    self.togglePaycheck = function() end -- paychecks are handled by uq-core
    self.updateCoords = function() end
    self.getCoords = function(asVector)
        local c = coordsOf(src, pd)
        if asVector then return vector3(c.x, c.y, c.z) end
        return c
    end
    self.setCoords = function(coords)
        TriggerClientEvent('esx:teleport', src, coords)
    end

    self.set = function(key, value)
        Variables[src][key] = value
        self.variables[key] = value
        TriggerClientEvent('esx:setPlayerData', src, key, value)
    end
    self.get = function(key)
        local value = Variables[src][key]
        if value == nil then value = ident[key] end
        return value
    end

    -- metadata (stored in the uq-core metadata key 'esx_meta') ---------------
    local function metaTable()
        local r = fresh(src)
        local m = r and r.PlayerData.metadata and r.PlayerData.metadata.esx_meta
        return type(m) == 'table' and m or {}
    end
    local function saveMeta(m)
        local r = fresh(src)
        if r then r.Functions.SetMetaData('esx_meta', m) end
    end
    self.getMeta = function(index, subIndex)
        local m = metaTable()
        if index == nil then return m end
        local value = m[index]
        if subIndex ~= nil and type(value) == 'table' then
            if type(subIndex) == 'table' then
                local out = {}
                for _, key in ipairs(subIndex) do out[key] = value[key] end
                return out
            end
            return value[subIndex]
        end
        return value
    end
    self.setMeta = function(index, value, subValue)
        if index == nil then return end
        local m = metaTable()
        if subValue ~= nil then
            if type(m[index]) ~= 'table' then m[index] = {} end
            m[index][value] = subValue
        else
            m[index] = value
        end
        saveMeta(m)
    end
    self.clearMeta = function(index)
        local m = metaTable()
        m[index] = nil
        saveMeta(m)
    end

    -- money / accounts -------------------------------------------------------
    local function balance(account)
        local r = fresh(src)
        return r and r.PlayerData.money and r.PlayerData.money[moneyType(account)] or 0
    end

    self.getMoney = function() return balance('money') end
    self.addMoney = function(amount, reason) return self.addAccountMoney('money', amount, reason) end
    self.removeMoney = function(amount, reason) return self.removeAccountMoney('money', amount, reason) end
    self.setMoney = function(amount, reason) return self.setAccountMoney('money', amount, reason) end

    self.getAccount = function(account)
        if not Config.Accounts[account] then return nil end
        return { name = account, money = balance(account), label = Config.Accounts[account] }
    end
    self.getAccounts = function(minimal)
        local out = {}
        for _, account in ipairs(Config.AccountOrder) do
            if minimal then
                out[account] = balance(account)
            else
                out[#out + 1] = { name = account, money = balance(account), label = Config.Accounts[account] }
            end
        end
        return out
    end

    self.addAccountMoney = function(account, amount, reason)
        amount = round(amount)
        if amount < 0 then return false end
        local r = fresh(src)
        if not r then return false end
        return r.Functions.AddMoney(moneyType(account), amount, reason or 'esx') or false
    end
    self.removeAccountMoney = function(account, amount, reason)
        amount = round(amount)
        if amount < 0 then return false end
        local r = fresh(src)
        if not r then return false end
        return r.Functions.RemoveMoney(moneyType(account), amount, reason or 'esx') or false
    end
    self.setAccountMoney = function(account, amount, reason)
        amount = round(amount)
        if amount < 0 then return false end
        local r = fresh(src)
        if not r then return false end
        return r.Functions.SetMoney(moneyType(account), amount, reason or 'esx') or false
    end

    -- job --------------------------------------------------------------------
    self.getJob = function()
        local r = fresh(src)
        return toESXJob(r and r.PlayerData.job)
    end
    self.setJob = function(job, grade, onDuty)
        job = tostring(job)
        grade = tostring(grade or 0)
        if not ESX.DoesJobExist(job, grade) then
            warn(('setJob: job "%s" grade "%s" does not exist'):format(job, grade))
            return
        end
        local r = fresh(src)
        if not r then return end
        r.Functions.SetJob(job, grade)
        if onDuty ~= nil then r.Functions.SetJobDuty(onDuty) end
    end

    -- inventory --------------------------------------------------------------
    self.getInventory = function(minimal)
        local r = fresh(src)
        local c = r and countItems(r.PlayerData) or {}
        if minimal then
            local out = {}
            for name, count in pairs(c) do
                if count > 0 then out[name] = count end
            end
            return out
        end
        local list = {}
        for name, count in pairs(c) do
            local entry = itemTable(name, count)
            if entry and count > 0 then list[#list + 1] = entry end
        end
        table.sort(list, function(a, b) return a.name < b.name end)
        return list
    end

    self.getInventoryItem = function(name)
        local entry = itemTable(name, liveCount(src, name))
        if not entry then
            warn(('getInventoryItem: unknown item "%s"'):format(tostring(name)))
        end
        return entry
    end

    self.addInventoryItem = function(name, count, metadata, slot)
        count = round(count)
        if count <= 0 or not ESX.Items[name] then return false end
        if not inventoryReady() then warn('uq-inventory is not started') return false end
        local info = type(metadata) == 'table' and metadata or nil
        local ok = inv():AddItem(src, name, count, type(slot) == 'number' and slot or nil, info, 'esx-bridge')
        if ok then
            local total = liveCount(src, name)
            TriggerEvent('esx:onAddInventoryItem', src, name, total)
            TriggerClientEvent('esx:addInventoryItem', src, name, total, false)
        end
        return ok and true or false
    end

    self.removeInventoryItem = function(name, count, metadata, slot)
        count = round(count)
        if count <= 0 or not ESX.Items[name] then return false end
        if not inventoryReady() then warn('uq-inventory is not started') return false end
        if liveCount(src, name) < count then return false end
        local ok = inv():RemoveItem(src, name, count, type(slot) == 'number' and slot or nil, 'esx-bridge')
        if ok then
            local total = liveCount(src, name)
            TriggerEvent('esx:onRemoveInventoryItem', src, name, total)
            TriggerClientEvent('esx:removeInventoryItem', src, name, total, false)
        end
        return ok and true or false
    end

    self.setInventoryItem = function(name, count)
        count = round(count)
        if count < 0 or not ESX.Items[name] then return false end
        local current = liveCount(src, name)
        if count > current then
            return self.addInventoryItem(name, count - current)
        elseif count < current then
            return self.removeInventoryItem(name, current - count)
        end
        return true
    end

    self.canCarryItem = function(name, count)
        if not ESX.Items[name] or not inventoryReady() then return false end
        local ok = inv():CanAddItem(src, name, round(count))
        return ok and true or false
    end

    self.canSwapItem = function(firstItem, firstItemCount, testItem, testItemCount)
        local first, test = ESX.Items[firstItem], ESX.Items[testItem]
        if not first or not test then return false end
        if liveCount(src, firstItem) < firstItemCount then return false end
        local r = fresh(src)
        local _, total = countItems(r.PlayerData)
        local current = total / Config.WeightScale
        local result = current - first.weight * firstItemCount + test.weight * testItemCount
        return ESX.Math.Round(result) <= Config.MaxWeight
    end

    self.getWeight = function()
        local r = fresh(src)
        local _, total = countItems(r.PlayerData)
        return total / Config.WeightScale
    end
    self.getMaxWeight = function() return Config.MaxWeight end
    self.setMaxWeight = function() end -- weight limit is configured in uq-inventory

    -- weapons (uq-inventory weapon items) ------------------------------------
    self.getLoadout = function(minimal)
        local r = fresh(src)
        local _, _, list = countItems(r.PlayerData)
        if minimal then
            local out = {}
            for _, w in ipairs(list) do out[w.name] = { ammo = w.ammo, tintIndex = w.tintIndex, components = {} } end
            return out
        end
        return list
    end
    self.hasWeapon = function(weaponName)
        weaponName = tostring(weaponName):upper()
        for _, w in ipairs(self.getLoadout()) do
            if w.name == weaponName then return true end
        end
        return false
    end
    self.getWeapon = function(weaponName)
        weaponName = tostring(weaponName):upper()
        for i, w in ipairs(self.getLoadout()) do
            if w.name == weaponName then return i, w end
        end
        return nil
    end
    self.addWeapon = function(weaponName, ammo)
        if not inventoryReady() then return false end
        local name = tostring(weaponName):lower()
        if not ESX.Items[name] then return false end
        local ok = inv():AddItem(src, name, 1, nil, { ammo = tonumber(ammo) or 0, quality = 100 }, 'esx-bridge')
        return ok and true or false
    end
    self.removeWeapon = function(weaponName)
        if not inventoryReady() then return false end
        local ok = inv():RemoveItem(src, tostring(weaponName):lower(), 1, nil, 'esx-bridge')
        return ok and true or false
    end
    -- components, tints and ammo are handled by uq-weapons / uq-inventory
    self.addWeaponComponent = function() end
    self.removeWeaponComponent = function() end
    self.addWeaponAmmo = function() end
    self.removeWeaponAmmo = function() end
    self.updateWeaponAmmo = function() end
    self.setWeaponTint = function() end
    self.hasWeaponComponent = function() return false end
    self.getWeaponTint = function() return 0 end

    -- notifications ----------------------------------------------------------
    self.showNotification = function(message, notifyType, length)
        TriggerClientEvent('esx:showNotification', src, message, notifyType, length)
    end
    self.showHelpNotification = function(message, thisFrame, beep, duration)
        TriggerClientEvent('esx:showHelpNotification', src, message, thisFrame, beep, duration)
    end
    self.showAdvancedNotification = function(sender, subject, message, textureDict, iconType, flash, saveToBrief, hudColorIndex)
        TriggerClientEvent('esx:showAdvancedNotification', src, sender, subject, message, textureDict, iconType, flash, saveToBrief, hudColorIndex)
    end

    return self
end

-- ───────────────────────────── players ──────────────────────────────────────

function ESX.GetPlayerFromId(source) return buildPlayer(source) end

function ESX.GetPlayerFromIdentifier(identifier)
    if not identifier then return nil end
    for src, player in pairs(uq:GetUQPlayers() or {}) do
        local pd = player.PlayerData
        if pd.citizenid == identifier or pd.license == identifier
            or (pd.metadata and pd.metadata.esx_identifier == identifier) then
            return buildPlayer(src)
        end
    end
    return nil
end

function ESX.GetPlayers()
    local out = {}
    for src in pairs(uq:GetUQPlayers() or {}) do out[#out + 1] = tonumber(src) end
    return out
end

--- ESX.GetExtendedPlayers() / ('job', 'police') / ('group', 'admin') / (key, value, {filters})
function ESX.GetExtendedPlayers(key, val)
    local out = {}
    for _, src in ipairs(ESX.GetPlayers()) do
        local xPlayer = buildPlayer(src)
        if xPlayer then
            if key == nil then
                out[#out + 1] = xPlayer
            elseif key == 'job' then
                if xPlayer.job.name == val then out[#out + 1] = xPlayer end
            elseif type(val) == 'table' then
                for _, v in ipairs(val) do
                    if xPlayer[key] == v then out[#out + 1] = xPlayer break end
                end
            elseif xPlayer[key] == val then
                out[#out + 1] = xPlayer
            end
        end
    end
    return out
end

function ESX.GetIdentifier(playerId)
    local license = uq:GetIdentifier(playerId, 'license')
    if license and Config.StripIdentifierPrefix then
        license = license:gsub('^license:', '')
    end
    return license
end

function ESX.SavePlayer(xPlayer, cb)
    if xPlayer then PlayerLib.Save(xPlayer.source) end
    if cb then cb() end
end

function ESX.SavePlayers(cb)
    for _, src in ipairs(ESX.GetPlayers()) do PlayerLib.Save(src) end
    if cb then cb() end
end

-- ESX 1.9 player function overrides are not needed (xPlayer is built on demand)
function ESX.RegisterPlayerFunctionOverrides() end
function ESX.SetPlayerFunctionOverride() end

-- pickups are not part of uq-inventory
function ESX.CreatePickup() warn('ESX.CreatePickup is not supported by the bridge') end
function ESX.RemovePickup() end

-- ───────────────────────────── usable items ─────────────────────────────────

function ESX.RegisterUsableItem(name, cb)
    UsableItems[name] = cb
    uq:CreateUseableItem(name, function(source, item)
        cb(source, item.name, item.info)
    end)
end

function ESX.UseItem(source, item, ...)
    if UsableItems[item] then UsableItems[item](source, item, ...) end
end

function ESX.GetUsableItems()
    local out = {}
    for name in pairs(UsableItems) do out[name] = true end
    return out
end

-- ───────────────────────────── callbacks ────────────────────────────────────

function ESX.RegisterServerCallback(name, cb)
    ServerCallbacks[name] = cb
end

function ESX.DoesServerCallbackExist(name)
    return ServerCallbacks[name] ~= nil
end

function ESX.TriggerServerCallback(name, requestId, source, cb, ...)
    if not ServerCallbacks[name] then
        return warn(('TriggerServerCallback: callback "%s" does not exist'):format(tostring(name)))
    end
    ServerCallbacks[name](source, cb, ...)
end

RegisterNetEvent('esx:triggerServerCallback', function(name, requestId, invoker, ...)
    local src = source
    if not ServerCallbacks[name] then
        return warn(('Server callback "%s" does not exist (invoked by %s)'):format(tostring(name), tostring(invoker)))
    end
    ServerCallbacks[name](src, function(...)
        TriggerClientEvent('esx:serverCallback', src, requestId, invoker, ...)
    end, ...)
end)

local clientRequests, clientRequestId = {}, 0

function ESX.TriggerClientCallback(player, eventName, callback, ...)
    clientRequests[clientRequestId] = callback
    TriggerClientEvent('esx:triggerClientCallback', player, eventName, clientRequestId, GetInvokingResource() or 'unknown', ...)
    clientRequestId = clientRequestId < 65535 and clientRequestId + 1 or 0
end

RegisterNetEvent('esx:clientCallback', function(requestId, invoker, ...)
    local cb = clientRequests[requestId]
    if not cb then return end
    clientRequests[requestId] = nil
    cb(...)
end)

-- ───────────────────────────── commands ─────────────────────────────────────

local function parseArguments(src, suggestion, args)
    local parsed, failure = { raw = args }, nil
    local list = suggestion and suggestion.arguments
    if not list then return parsed end
    if suggestion.validate and #args ~= #list then
        return parsed, 'invalid argument count'
    end
    for i, def in ipairs(list) do
        local value = args[i]
        if def.validate == false or def.type == 'any' then
            parsed[def.name] = value
        elseif value == nil then
            failure = failure or ('missing argument: ' .. tostring(def.name))
        elseif def.type == 'number' then
            local n = tonumber(value)
            if n then parsed[def.name] = n else failure = ('argument %s must be a number'):format(def.name) end
        elseif def.type == 'player' or def.type == 'playerId' then
            local id = value == 'me' and src or tonumber(value)
            local xPlayer = id and buildPlayer(id)
            if xPlayer then parsed[def.name] = xPlayer else failure = 'player not online' end
        elseif def.type == 'string' then
            parsed[def.name] = tostring(value)
        elseif def.type == 'item' then
            if ESX.Items[value] then parsed[def.name] = value else failure = 'unknown item' end
        elseif def.type == 'weapon' then
            parsed[def.name] = tostring(value):upper()
        else
            parsed[def.name] = value
        end
    end
    return parsed, failure
end

function ESX.RegisterCommand(name, group, cb, allowConsole, suggestion)
    if type(name) == 'table' then
        for _, n in ipairs(name) do ESX.RegisterCommand(n, group, cb, allowConsole, suggestion) end
        return
    end
    if Commands[name] then warn(('command "%s" is registered again, the old one is replaced'):format(name)) end
    Commands[name] = { group = group, cb = cb, allowConsole = allowConsole, suggestion = suggestion }

    RegisterCommand(name, function(src, args)
        local command = Commands[name]
        local xPlayer = src ~= 0 and buildPlayer(src) or false
        if src ~= 0 and not xPlayer then return end
        if not xPlayer and not command.allowConsole then
            return warn(('command "%s" cannot be used from the console'):format(name))
        end
        local function showError(message)
            if xPlayer then
                TriggerClientEvent('chat:addMessage', src, { args = { '^1SYSTEM', message } })
            else
                warn(message)
            end
        end
        if xPlayer and (GroupRank[command.group or 'user'] or 0) > (GroupRank[getGroupOf(src)] or 0) then
            return showError('You do not have permission to use this command')
        end
        local parsed, failure = parseArguments(src, command.suggestion, args)
        if failure then return showError(failure) end
        command.cb(xPlayer, parsed, showError)
    end, false)

    if suggestion then
        suggestion.arguments = suggestion.arguments or {}
        suggestion.help = suggestion.help or ''
    end
end

-- chat suggestions for the commands registered through ESX.RegisterCommand
local function sendSuggestions(src)
    for name, command in pairs(Commands) do
        local s = command.suggestion
        if s then
            TriggerClientEvent('chat:addSuggestion', src, '/' .. name, s.help or '', s.arguments or {})
        end
    end
end

-- ───────────────────────────── OneSync helpers ──────────────────────────────

ESX.OneSync = {}

local function asVector(coords)
    return vector3(coords.x, coords.y, coords.z)
end

function ESX.OneSync.GetPlayersInArea(coords, maxDistance)
    local origin, out = asVector(coords), {}
    for _, id in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(id)
        if ped and ped ~= 0 then
            local pedCoords = GetEntityCoords(ped)
            local dist = #(pedCoords - origin)
            if dist <= maxDistance then
                out[#out + 1] = { id = tonumber(id), ped = ped, coords = pedCoords, dist = dist }
            end
        end
    end
    return out
end

function ESX.OneSync.GetClosestPlayer(coords, maxDistance)
    local best, bestDist = nil, maxDistance or math.huge
    for _, player in ipairs(ESX.OneSync.GetPlayersInArea(coords, bestDist)) do
        if player.dist <= bestDist then best, bestDist = player, player.dist end
    end
    return best, best and best.dist or nil
end

function ESX.OneSync.SpawnVehicle(model, coords, heading, properties, cb)
    if type(model) == 'string' then model = joaat(model) end
    local at = asVector(coords)
    CreateThread(function()
        local entity = CreateVehicleServerSetter(model, 'automobile', at.x, at.y, at.z, heading or 0.0)
        local waited = 0
        while not DoesEntityExist(entity) and waited < 100 do
            Wait(50)
            waited = waited + 1
        end
        if not DoesEntityExist(entity) then
            if cb then cb(nil) end
            return
        end
        local netId = NetworkGetNetworkIdFromEntity(entity)
        if properties then
            local owner = NetworkGetEntityOwner(entity)
            if owner and owner ~= 0 then
                TriggerClientEvent('esx:setVehicleProperties', owner, netId, properties)
            end
        end
        if cb then cb(netId) end
    end)
end

function ESX.OneSync.SpawnPed(model, coords, heading, cb)
    if type(model) == 'string' then model = joaat(model) end
    local at = asVector(coords)
    CreateThread(function()
        local entity = CreatePed(0, model, at.x, at.y, at.z, heading or 0.0, true, true)
        local waited = 0
        while not DoesEntityExist(entity) and waited < 100 do
            Wait(50)
            waited = waited + 1
        end
        if cb then cb(DoesEntityExist(entity) and NetworkGetNetworkIdFromEntity(entity) or nil) end
    end)
end

function ESX.OneSync.SpawnObject(model, coords, heading, cb)
    if type(model) == 'string' then model = joaat(model) end
    local at = asVector(coords)
    CreateThread(function()
        local entity = CreateObject(model, at.x, at.y, at.z, true, true, false)
        local waited = 0
        while not DoesEntityExist(entity) and waited < 100 do
            Wait(50)
            waited = waited + 1
        end
        if DoesEntityExist(entity) then SetEntityHeading(entity, heading or 0.0) end
        if cb then cb(DoesEntityExist(entity) and NetworkGetNetworkIdFromEntity(entity) or nil) end
    end)
end

-- ───────────────────────────── uq-core -> esx:* events ──────────────────────

--- Makes sure the character has every ESX account (black_money does not exist in uq-core)
local function ensureAccounts(src)
    local raw = fresh(src)
    if not raw then return end
    local money, changed = raw.PlayerData.money or {}, false
    for _, mtype in pairs(Config.AccountMap) do
        if money[mtype] == nil then
            money[mtype] = 0
            changed = true
        end
    end
    if changed then raw.Functions.SetPlayerData('money', money) end
end

local function clientPlayerData(xPlayer)
    return {
        identifier = xPlayer.identifier,
        accounts = xPlayer.accounts,
        coords = xPlayer.coords,
        inventory = xPlayer.inventory,
        job = xPlayer.job,
        loadout = xPlayer.loadout,
        maxWeight = xPlayer.maxWeight,
        money = xPlayer.getMoney(),
        sex = xPlayer.variables.sex,
        firstName = xPlayer.variables.firstName,
        lastName = xPlayer.variables.lastName,
        dateofbirth = xPlayer.variables.dateofbirth,
        height = xPlayer.variables.height,
        group = xPlayer.group,
        metadata = xPlayer.metadata,
    }
end

local function announceLoaded(src)
    ensureAccounts(src)

    local raw = fresh(src)
    if not raw then return end
    local isNew = not (raw.PlayerData.metadata and raw.PlayerData.metadata.esx_loaded)
    if isNew then raw.Functions.SetMetaData('esx_loaded', true) end

    local xPlayer = buildPlayer(src)
    if not xPlayer then return end

    Loaded[src] = true
    LastJob[src] = xPlayer.job
    sendSuggestions(src)

    TriggerEvent('esx:playerLoaded', src, xPlayer, isNew)
    TriggerClientEvent('esx:playerLoaded', src, clientPlayerData(xPlayer), isNew)
end

AddEventHandler('UQCore:Server:PlayerLoaded', function(player)
    local pd = player and player.PlayerData
    if pd and pd.source then announceLoaded(pd.source) end
end)

AddEventHandler('UQCore:Server:OnPlayerUpdated', function(src, key, val)
    if key ~= 'job' or not Loaded[src] or type(val) ~= 'table' then return end
    local job = toESXJob(val)
    local last = LastJob[src]
    if last and last.name == job.name and last.grade == job.grade and last.onDuty == job.onDuty then return end
    LastJob[src] = job
    TriggerEvent('esx:setJob', src, job, last or job)
    TriggerClientEvent('esx:setJob', src, job, last or job)
end)

AddEventHandler('UQCore:Server:OnMoneyChange', function(src, mtype)
    local account = reverseAccounts[mtype]
    if not account or not Loaded[src] then return end
    local raw = fresh(src)
    if not raw then return end
    local money = raw.PlayerData.money and raw.PlayerData.money[mtype] or 0
    TriggerClientEvent('esx:setAccountMoney', src, { name = account, money = money, label = Config.Accounts[account] })
end)

AddEventHandler('UQCore:Server:OnPlayerUnload', function(src)
    if Loaded[src] then
        TriggerEvent('esx:playerLogout', src)
        TriggerClientEvent('esx:onPlayerLogout', src)
    end
    Loaded[src], LastJob[src], Variables[src] = nil, nil, nil
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    if Loaded[src] then TriggerEvent('esx:playerDropped', src, reason) end
    Loaded[src], LastJob[src], Variables[src] = nil, nil, nil
end)

AddEventHandler('UQCore:Server:UpdateObject', function()
    cache.items = nil
    ESX.RefreshJobs()
    refreshItems()
end)

-- death: the client part of the bridge reports it, scripts listen to esx:onPlayerDeath
RegisterNetEvent('uq_esx:onPlayerDeath', function(data)
    local src = source
    if type(data) ~= 'table' then data = {} end
    data.victim = src
    TriggerEvent('esx:onPlayerDeath', data)
end)

-- ───────────────────────────── start ────────────────────────────────────────

ESX.RefreshJobs()
refreshItems()

-- characters that are already online when this resource (re)starts
CreateThread(function()
    Wait(1000)
    for _, src in ipairs(ESX.GetPlayers()) do
        if not Loaded[src] then announceLoaded(src) end
    end
end)

print(('^2[es_extended]^7 UniqCore bridge started (ESX API on top of uq-core %s)'):format(tostring(uq:GetCoreVersion() or '?')))
