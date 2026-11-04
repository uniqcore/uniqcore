--[[
    qbx_core -> UniqCore bridge (server)

    Registers the exports and events of Qbox's `qbx_core` and forwards them to `uq-core`, so
    Qbox scripts (exports.qbx_core:GetPlayer(...), qbx_core:server:* events, ...) and QBCore
    scripts run on the same UniqCore server.

    Player objects come from uq-core and are patched to look like Qbox players (see
    shared/groups.lua). Multi-job / multi-gang is emulated through metadata.uq_groups.
]]

local uq = exports['uq-core']
local B = UQBridge
local DEFAULT_JOB, DEFAULT_GANG = B.DEFAULT_JOB, B.DEFAULT_GANG

-- Cross-resource tables are copies: uq-core's own Player table (UQCore.Player.*) is fetched once.
local PlayerLib = uq:GetCoreObject({ 'Player' }).Player

-- ───────────────────────────── helpers ──────────────────────────────────────

local function err(code, message)
    return { code = code, message = message or code }
end

local function lower(value)
    return tostring(value or ''):lower()
end

local groupCache = {}
local function getJobs()
    if not groupCache.jobs then groupCache.jobs = B.convertGroups(uq:GetShared('Jobs')) end
    return groupCache.jobs
end

local function getGangs()
    if not groupCache.gangs then groupCache.gangs = B.convertGroups(uq:GetShared('Gangs')) end
    return groupCache.gangs
end

-- uq-core fires this after any job / gang / item change
AddEventHandler('UQCore:Server:UpdateObject', function() groupCache = {} end)

--- Builds a uq-core style PlayerData.job for a job + grade
local function toUQJob(name, grade)
    local job = getJobs()[name]
    local g = job and job.grades[grade]
    if not g then return nil end
    return {
        name = name,
        label = job.label,
        onduty = job.defaultDuty or false,
        type = job.type or 'none',
        isboss = g.isboss or false,
        grade = { name = g.name, level = grade, payment = g.payment or 0, isboss = g.isboss or false },
    }
end

local function toUQGang(name, grade)
    local gang = getGangs()[name]
    local g = gang and gang.grades[grade]
    if not g then return nil end
    return {
        name = name,
        label = gang.label,
        isboss = g.isboss or false,
        grade = { name = g.name, level = grade, isboss = g.isboss or false },
    }
end

local function decode(value)
    if type(value) == 'string' then return json.decode(value) or {} end
    return value or {}
end

-- ───────────────────────────── offline players ──────────────────────────────

local function loadOffline(citizenid)
    local row = MySQL.single.await('SELECT * FROM players WHERE citizenid = ?', { citizenid })
    if not row then return nil end
    row.money = decode(row.money)
    row.charinfo = decode(row.charinfo)
    row.metadata = decode(row.metadata)
    row.job = decode(row.job)
    row.gang = decode(row.gang)
    if not row.job.name then row.job = toUQJob(DEFAULT_JOB, 0) end
    if not row.gang.name then row.gang = toUQGang(DEFAULT_GANG, 0) end
    return row
end

local function saveOffline(pd)
    MySQL.update.await(
        'UPDATE players SET money = ?, charinfo = ?, job = ?, gang = ?, metadata = ? WHERE citizenid = ?',
        { json.encode(pd.money), json.encode(pd.charinfo), json.encode(pd.job), json.encode(pd.gang),
            json.encode(pd.metadata), pd.citizenid })
end

-- ───────────────────────────── player lookup ────────────────────────────────

---@param identifier string e.g. 'license:xxxx'
---@return integer source (0 if nobody)
local function GetSource(identifier)
    for _, src in ipairs(GetPlayers()) do
        for _, id in ipairs(GetPlayerIdentifiers(src)) do
            if id == identifier then
                return tonumber(src)
            end
        end
    end
    return 0
end

--- Turns a uq-core player into a Qbox-shaped player (patches PlayerData and SetJob / SetGang)
local applyGroupMeta
local setPrimary

local function wrap(player)
    if not player or not player.PlayerData then return nil end
    local pd = B.enrich(player.PlayerData)
    local src = pd.source
    local F = player.Functions
    if not F then return player end

    -- Qbox returns (success, errorResult) and keeps the old primary in the group list
    local function setGroup(kind, name, grade)
        name = lower(name)
        grade = tonumber(grade) or 0
        local list = kind == 'job' and getJobs() or getGangs()
        if not list[name] then return false, err(kind .. '_not_found', ('%s %s does not exist'):format(kind, name)) end
        if not list[name].grades[grade] then
            return false, err('grade_not_found', ('%s %s has no grade %s'):format(kind, name, grade))
        end
        local default = kind == 'job' and DEFAULT_JOB or DEFAULT_GANG
        local ent = { source = src, Functions = F, PlayerData = pd }
        local primary = pd[kind]
        if primary and primary.name ~= default and primary.name ~= name then
            -- Qbox replaces the old primary group when setting a new one
            applyGroupMeta(ent, kind, primary.name, nil)
        end
        if name ~= default then applyGroupMeta(ent, kind, name, grade) end
        return setPrimary(ent, kind, name, grade)
    end

    -- copy the method table instead of changing the one we received
    local methods = {}
    for name, fn in pairs(F) do methods[name] = fn end
    methods.SetJob = function(name, grade) return setGroup('job', name, grade) end
    methods.SetGang = function(name, grade) return setGroup('gang', name, grade) end
    player.Functions = methods
    player.SetJob, player.SetGang = nil, nil
    return player
end

local function rawPlayer(src)
    return uq:GetPlayer(src)
end

--- Resolves a source or a citizenid (online or offline) to an entity table:
---  { Offline = bool, PlayerData = table, Functions = table?, source = number? }
local function resolve(identifier)
    if identifier == nil then return nil end
    local src = tonumber(identifier)
    local raw
    if src then
        raw = rawPlayer(src)
    else
        raw = uq:GetPlayerByCitizenId(identifier)
        if not raw then
            local s = GetSource(identifier)
            if s ~= 0 then raw = rawPlayer(s) end
        end
        if not raw then
            local row = loadOffline(identifier)
            if row then return { Offline = true, PlayerData = row } end
            return nil
        end
    end
    if not raw or not raw.PlayerData then return nil end
    return { Offline = false, PlayerData = raw.PlayerData, Functions = raw.Functions, source = raw.PlayerData.source }
end

-- ───────────────────────────── metadata helpers ─────────────────────────────

local function readMeta(ent, key)
    -- online: ask uq-core directly (PlayerData is only a snapshot)
    if not ent.Offline and ent.Functions then return ent.Functions.GetMetaData(key) end
    return ent.PlayerData.metadata and ent.PlayerData.metadata[key]
end

local function writeMeta(ent, key, value)
    if ent.Offline then
        ent.PlayerData.metadata[key] = value
        saveOffline(ent.PlayerData)
    else
        ent.Functions.SetMetaData(key, value)
        ent.PlayerData.metadata[key] = value
    end
end

---@param ent table
---@param kind 'job'|'gang'
---@param name string
---@param grade integer? nil removes the membership
function applyGroupMeta(ent, kind, name, grade)
    local meta = readMeta(ent, 'uq_groups')
    meta = type(meta) == 'table' and meta or {}
    local key = kind == 'job' and 'jobs' or 'gangs'
    meta[key] = type(meta[key]) == 'table' and meta[key] or {}
    meta[key][name] = grade
    writeMeta(ent, 'uq_groups', meta)
end

--- Sets the primary job / gang of an entity (online or offline)
function setPrimary(ent, kind, name, grade)
    if ent.Offline then
        local pd = ent.PlayerData
        if kind == 'job' then pd.job = toUQJob(name, grade) else pd.gang = toUQGang(name, grade) end
        saveOffline(pd)
        return true
    end
    -- uq-core's own methods take the grade as string
    local fresh = rawPlayer(ent.source)
    if not fresh then return false, err('player_not_found') end
    local ok
    if kind == 'job' then ok = fresh.Functions.SetJob(name, tostring(grade)) else ok = fresh.Functions.SetGang(name, tostring(grade)) end
    if not ok then return false, err('set_failed', ('could not set %s %s'):format(kind, name)) end
    return true
end

local function fireGroupUpdate(ent, name, grade)
    if ent.Offline then return end
    TriggerEvent('qbx_core:server:onGroupUpdate', ent.source, name, grade)
    TriggerClientEvent('qbx_core:client:onGroupUpdate', ent.source, name, grade)
end

-- ───────────────────────────── player getters ───────────────────────────────

local function GetPlayer(identifier)
    if identifier == nil then return nil end
    local src = tonumber(identifier)
    if not src and type(identifier) == 'string' then
        local s = GetSource(identifier)
        if s == 0 then return nil end
        src = s
    end
    return wrap(rawPlayer(src))
end

local function GetPlayerByCitizenId(citizenid)
    return wrap(uq:GetPlayerByCitizenId(citizenid))
end

local function GetOfflinePlayer(citizenid)
    if not citizenid then return nil end
    local row = loadOffline(citizenid)
    if not row then return nil end
    local ent = { Offline = true, PlayerData = row }
    B.enrich(row)
    return {
        Offline = true,
        PlayerData = row,
        Functions = {
            AddMoney = function(t, a, r) return exports.qbx_core:AddMoney(citizenid, t, a, r) end,
            RemoveMoney = function(t, a, r) return exports.qbx_core:RemoveMoney(citizenid, t, a, r) end,
            SetMoney = function(t, a, r) return exports.qbx_core:SetMoney(citizenid, t, a, r) end,
            GetMoney = function(t) return exports.qbx_core:GetMoney(citizenid, t) end,
            SetMetaData = function(k, v) return exports.qbx_core:SetMetadata(citizenid, k, v) end,
            GetMetaData = function(k) return exports.qbx_core:GetMetadata(citizenid, k) end,
            SetJob = function(n, g) return exports.qbx_core:SetJob(citizenid, n, g) end,
            SetGang = function(n, g) return exports.qbx_core:SetGang(citizenid, n, g) end,
            Save = function() saveOffline(ent.PlayerData) end,
        },
    }
end

local function GetQBPlayers()
    local out = {}
    for src, player in pairs(uq:GetUQPlayers() or {}) do
        out[src] = wrap(player)
    end
    return out
end

local function GetPlayersData()
    local out = {}
    for _, player in pairs(uq:GetUQPlayers() or {}) do
        out[#out + 1] = B.enrich(player.PlayerData)
    end
    return out
end

exports('GetSource', GetSource)
exports('GetUserId', function() return nil end)
exports('GetPlayer', GetPlayer)
exports('GetPlayerByCitizenId', GetPlayerByCitizenId)
exports('GetPlayerByUserId', function() return nil end)
exports('GetPlayerByPhone', function(number) return wrap(uq:GetPlayerByPhone(number)) end)
exports('GetOfflinePlayer', GetOfflinePlayer)
exports('GetQBPlayers', GetQBPlayers)
exports('GetPlayersData', GetPlayersData)

-- ───────────────────────────── duty / buckets / usable items ────────────────

exports('GetDutyCountJob', function(job)
    local list, count = uq:GetPlayersByJob(job, true)
    list = list or {}
    return count or #list, list
end)

exports('GetDutyCountType', function(jobType)
    local amount, sources = 0, {}
    for src, player in pairs(uq:GetUQPlayers() or {}) do
        local job = player.PlayerData.job
        if job and job.type == jobType and job.onduty then
            amount = amount + 1
            sources[#sources + 1] = src
        end
    end
    return amount, sources
end)

exports('GetBucketObjects', function() return uq:GetBucketObjects() end)
exports('SetPlayerBucket', function(source, bucket) return uq:SetPlayerBucket(source, bucket) end)
exports('SetEntityBucket', function(entity, bucket) return uq:SetEntityBucket(entity, bucket) end)
exports('GetPlayersInBucket', function(bucket) return uq:GetPlayersInBucket(bucket) end)
exports('GetEntitiesInBucket', function(bucket) return uq:GetEntitiesInBucket(bucket) end)

exports('CreateUseableItem', function(item, cb) return uq:CreateUseableItem(item, cb) end)
exports('CanUseItem', function(item)
    local usable = uq:CanUseItem(item)
    return usable and usable.func or nil
end)

-- ───────────────────────────── permissions / bans / misc ────────────────────

exports('IsWhitelisted', function(identifier)
    if tonumber(identifier) then return uq:IsWhitelisted(tonumber(identifier)) end
    local config = uq:GetCoreObject({ 'Config' }).Config.Server
    if not config.Whitelist then return true end
    return IsPrincipalAceAllowed(('identifier.%s'):format(identifier), config.WhitelistPermission) and true or false
end)
exports('AddPermission', function(source, permission) return uq:AddPermission(source, permission) end)
exports('RemovePermission', function(source, permission) return uq:RemovePermission(source, permission) end)
exports('HasPermission', function(source, permission) return uq:HasPermission(source, permission) end)
exports('GetPermission', function(source) return uq:GetPermission(source) end)
exports('IsOptin', function(source) return uq:IsOptin(source) end)
exports('ToggleOptin', function(source) return uq:ToggleOptin(source) end)
exports('IsPlayerBanned', function(source) return uq:IsPlayerBanned(source) end)
exports('GetCoreVersion', function(invoking) return uq:GetCoreVersion(invoking) end)
exports('ExploitBan', function(playerId, origin) return uq:ExploitBan(playerId, origin) end)

--- Qbox Notify(source, text, type, duration, subTitle, position, style, icon, iconColor)
exports('Notify', function(source, text, notifyType, duration, subTitle)
    local message
    if type(text) == 'table' then
        local title, description = text.title, text.description or text.text
        message = (title and description) and ('%s: %s'):format(title, description) or (description or title)
    elseif subTitle then
        message = ('%s: %s'):format(text, subTitle)
    else
        message = text
    end
    -- uq-core knows primary / success / error
    local types = { success = 'success', error = 'error', primary = 'primary' }
    TriggerClientEvent('UQCore:Notify', source, message, types[notifyType] or 'primary', duration)
end)

exports('DeleteVehicle', function(vehicle)
    if DoesEntityExist(vehicle) then DeleteEntity(vehicle) end
end)
-- uq-core does not persist spawned vehicles; kept as no-ops so Qbox scripts do not error
exports('EnablePersistence', function() end)
exports('DisablePersistence', function() end)

-- ───────────────────────────── groups ───────────────────────────────────────

exports('GetJobs', getJobs)
exports('GetGangs', getGangs)
exports('GetJob', function(name) return getJobs()[name] end)
exports('GetGang', function(name) return getGangs()[name] end)

exports('HasPrimaryGroup', function(source, filter)
    local ent = resolve(source)
    return ent and B.hasPlayerGotGroup(filter, ent.PlayerData, true) or false
end)

exports('HasGroup', function(source, filter)
    local ent = resolve(source)
    return ent and B.hasPlayerGotGroup(filter, ent.PlayerData) or false
end)

exports('GetGroups', function(source)
    local ent = resolve(source)
    return ent and B.getGroups(ent.PlayerData) or {}
end)

exports('IsGradeBoss', function(group, grade)
    local data = getJobs()[group] or getGangs()[group]
    if not data or not data.grades[grade] then return nil end
    return data.grades[grade].isboss
end)

--- Primary members only (job / gang column of the players table)
exports('GetGroupMembers', function(group, groupType)
    local column = groupType == 'gang' and 'gang' or 'job'
    return MySQL.query.await(
        ('SELECT citizenid, CAST(JSON_UNQUOTE(JSON_EXTRACT(`%s`, \'$.grade.level\')) AS UNSIGNED) AS grade FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(`%s`, \'$.name\')) = ?')
        :format(column, column), { group })
end)

-- Group management (creating jobs / gangs at runtime)
local function toUQGroup(group)
    local out = { label = group.label, type = group.type, defaultDuty = group.defaultDuty, offDutyPay = group.offDutyPay, grades = {} }
    for level, grade in pairs(group.grades or {}) do
        out.grades[tostring(level)] = { name = grade.name, payment = grade.payment or 0, isboss = grade.isboss, bankAuth = grade.bankAuth }
    end
    return out
end

local function result(ok, code)
    if ok then return true end
    return false, err(code or 'failed')
end

exports('CreateJob', function(name, job) return result(uq:AddJob(name, toUQGroup(job))) end)
exports('CreateJobs', function(jobs)
    local converted = {}
    for name, job in pairs(jobs) do converted[name] = toUQGroup(job) end
    return result(uq:AddJobs(converted))
end)
exports('RemoveJob', function(name) return result(uq:RemoveJob(name)) end)
exports('CreateGangs', function(gangs)
    local converted = {}
    for name, gang in pairs(gangs) do converted[name] = toUQGroup(gang) end
    return result(uq:AddGangs(converted))
end)
exports('RemoveGang', function(name) return result(uq:RemoveGang(name)) end)

local function upsertData(kind, name, data)
    local shared = uq:GetShared(kind == 'job' and 'Jobs' or 'Gangs', name)
    if type(shared) ~= 'table' or not shared.grades then return false, err(kind .. '_not_found') end
    for key, value in pairs(data or {}) do
        if key ~= 'grades' then shared[key] = value end
    end
    return result(kind == 'job' and uq:UpdateJob(name, shared) or uq:UpdateGang(name, shared))
end

local function upsertGrade(kind, name, grade, data)
    local shared = uq:GetShared(kind == 'job' and 'Jobs' or 'Gangs', name)
    if type(shared) ~= 'table' or not shared.grades then return false, err(kind .. '_not_found') end
    if data == nil then
        shared.grades[tostring(grade)] = nil
    else
        shared.grades[tostring(grade)] = { name = data.name, payment = data.payment or 0, isboss = data.isboss, bankAuth = data.bankAuth }
    end
    return result(kind == 'job' and uq:UpdateJob(name, shared) or uq:UpdateGang(name, shared))
end

exports('UpsertJobData', function(name, data) return upsertData('job', name, data) end)
exports('UpsertGangData', function(name, data) return upsertData('gang', name, data) end)
exports('UpsertJobGrade', function(name, grade, data) return upsertGrade('job', name, grade, data) end)
exports('UpsertGangGrade', function(name, grade, data) return upsertGrade('gang', name, grade, data) end)
exports('RemoveJobGrade', function(name, grade) return upsertGrade('job', name, grade, nil) end)
exports('RemoveGangGrade', function(name, grade) return upsertGrade('gang', name, grade, nil) end)

-- ───────────────────────────── player groups (multi job / gang) ─────────────

local function addToGroup(kind, citizenid, name, grade)
    name = lower(name)
    grade = tonumber(grade) or 0
    local default = kind == 'job' and DEFAULT_JOB or DEFAULT_GANG
    if name == default then
        return false, err(default, ('players cannot be added to the %s group'):format(default))
    end
    local list = kind == 'job' and getJobs() or getGangs()
    if not list[name] then return false, err(kind .. '_not_found', ('%s %s does not exist'):format(kind, name)) end
    if not list[name].grades[grade] then return false, err('grade_not_found', ('%s %s has no grade %s'):format(kind, name, grade)) end

    local ent = resolve(citizenid)
    if not ent then return false, err('player_not_found', ('player %s not found'):format(citizenid)) end

    applyGroupMeta(ent, kind, name, grade)
    local primary = ent.PlayerData[kind]
    if primary and primary.name == name then
        local ok, e = setPrimary(ent, kind, name, grade)
        if not ok then return false, e end
    end
    fireGroupUpdate(ent, name, grade)
    return true
end

local function removeFromGroup(kind, citizenid, name)
    local default = kind == 'job' and DEFAULT_JOB or DEFAULT_GANG
    if name == default then
        return false, err(default, ('players cannot be removed from the %s group'):format(default))
    end
    local ent = resolve(citizenid)
    if not ent then return false, err('player_not_found', ('player %s not found'):format(citizenid)) end

    local jobs, gangs = B.getPlayerGroups(ent.PlayerData)
    local current = kind == 'job' and jobs or gangs
    if current[name] == nil then return true end

    applyGroupMeta(ent, kind, name, nil)
    local primary = ent.PlayerData[kind]
    if primary and primary.name == name then
        local ok, e = setPrimary(ent, kind, default, 0)
        if not ok then return false, e end
    end
    fireGroupUpdate(ent, name, nil)
    return true
end

local function setPrimaryGroup(kind, citizenid, name)
    name = lower(name)
    local default = kind == 'job' and DEFAULT_JOB or DEFAULT_GANG
    local ent = resolve(citizenid)
    if not ent then return false, err('player_not_found', ('player %s not found'):format(citizenid)) end
    local jobs, gangs = B.getPlayerGroups(ent.PlayerData)
    local current = kind == 'job' and jobs or gangs
    local grade = name == default and 0 or current[name]
    if not grade then
        return false, err('player_not_in_' .. kind, ('player %s does not have %s %s'):format(citizenid, kind, name))
    end
    local ok, e = setPrimary(ent, kind, name, grade)
    if not ok then return false, e end
    return true
end

exports('AddPlayerToJob', function(citizenid, name, grade) return addToGroup('job', citizenid, name, grade) end)
exports('AddPlayerToGang', function(citizenid, name, grade) return addToGroup('gang', citizenid, name, grade) end)
exports('RemovePlayerFromJob', function(citizenid, name) return removeFromGroup('job', citizenid, name) end)
exports('RemovePlayerFromGang', function(citizenid, name) return removeFromGroup('gang', citizenid, name) end)
exports('SetPlayerPrimaryJob', function(citizenid, name) return setPrimaryGroup('job', citizenid, name) end)
exports('SetPlayerPrimaryGang', function(citizenid, name) return setPrimaryGroup('gang', citizenid, name) end)

--- Qbox SetJob replaces the old primary job (`qbx:setJobReplaces`, default true) and adds the new one
local function setGroup(kind, identifier, name, grade)
    name = lower(name)
    grade = tonumber(grade) or 0
    local list = kind == 'job' and getJobs() or getGangs()
    if not list[name] then return false, err(kind .. '_not_found', ('%s %s does not exist'):format(kind, name)) end
    if not list[name].grades[grade] then return false, err('grade_not_found', ('%s %s has no grade %s'):format(kind, name, grade)) end
    local ent = resolve(identifier)
    if not ent then return false, err('player_not_found', ('player %s not found'):format(tostring(identifier))) end

    local default = kind == 'job' and DEFAULT_JOB or DEFAULT_GANG
    local primary = ent.PlayerData[kind]
    if primary and primary.name ~= default and primary.name ~= name then
        applyGroupMeta(ent, kind, primary.name, nil)
    end
    if name ~= default then applyGroupMeta(ent, kind, name, grade) end
    local ok, e = setPrimary(ent, kind, name, grade)
    if not ok then return false, e end
    return true
end

exports('SetJob', function(identifier, name, grade) return setGroup('job', identifier, name, grade) end)
exports('SetGang', function(identifier, name, grade) return setGroup('gang', identifier, name, grade) end)

exports('SetJobDuty', function(identifier, onDuty)
    local ent = resolve(identifier)
    if not ent or ent.Offline then return end
    ent.Functions.SetJobDuty(onDuty)
end)

-- ───────────────────────────── login / save / player data ───────────────────

exports('Login', function(source, citizenid, newData)
    local ok = PlayerLib.Login(source, citizenid, newData)
    if not ok then return false end
    return wrap(rawPlayer(source))
end)
exports('Logout', function(source) return PlayerLib.Logout(source) end)
exports('CreatePlayer', function(playerData, offline) return wrap(PlayerLib.CreatePlayer(playerData, offline)) end)
exports('Save', function(source) return PlayerLib.Save(source) end)
exports('SaveOffline', function(playerData) return PlayerLib.SaveOffline(playerData) end)
exports('DeleteCharacter', function(citizenid)
    PlayerLib.ForceDeleteCharacter(citizenid)
    TriggerEvent('qbx_core:server:characterDeleted', citizenid)
end)

exports('GenerateUniqueIdentifier', function(kind)
    local generators = {
        citizenid = function() return PlayerLib.CreateCitizenId() end,
        AccountNumber = function() return uq:GetCoreObject({ 'Functions' }).Functions.CreateAccountNumber() end,
        PhoneNumber = function() return uq:GetCoreObject({ 'Functions' }).Functions.CreatePhoneNumber() end,
        FingerId = function() return PlayerLib.CreateFingerId() end,
        WalletId = function() return PlayerLib.CreateWalletId() end,
        SerialNumber = function() return PlayerLib.CreateSerialNumber() end,
    }
    local generate = generators[kind]
    return generate and generate() or nil
end)

exports('SetPlayerData', function(identifier, key, value)
    local ent = resolve(identifier)
    if not ent or ent.Offline then return end
    ent.Functions.SetPlayerData(key, value)
end)

exports('UpdatePlayerData', function(identifier)
    local ent = resolve(identifier)
    if not ent or ent.Offline then return end
    ent.Functions.UpdatePlayerData()
end)

-- 'a.b.c' paths like Qbox
local function splitPath(path)
    local keys = {}
    for part in tostring(path):gmatch('[^%.]+') do keys[#keys + 1] = part end
    return keys
end

exports('GetMetadata', function(identifier, metadata)
    local ent = resolve(identifier)
    if not ent then return nil end
    local value = ent.PlayerData.metadata
    for _, key in ipairs(splitPath(metadata)) do
        if type(value) ~= 'table' then return nil end
        value = value[key]
    end
    return value
end)

exports('SetMetadata', function(identifier, metadata, value)
    local ent = resolve(identifier)
    if not ent then return end
    local keys = splitPath(metadata)
    if #keys == 0 then return end
    if #keys == 1 then
        writeMeta(ent, keys[1], value)
        return
    end
    local root = ent.PlayerData.metadata[keys[1]]
    if type(root) ~= 'table' then root = {} end
    local node = root
    for i = 2, #keys - 1 do
        if type(node[keys[i]]) ~= 'table' then node[keys[i]] = {} end
        node = node[keys[i]]
    end
    node[keys[#keys]] = value
    writeMeta(ent, keys[1], root)
end)

exports('SetCharInfo', function(identifier, key, value)
    local ent = resolve(identifier)
    if not ent then return end
    ent.PlayerData.charinfo[key] = value
    if ent.Offline then
        saveOffline(ent.PlayerData)
    else
        ent.Functions.SetPlayerData('charinfo', ent.PlayerData.charinfo)
    end
end)

-- ───────────────────────────── money ────────────────────────────────────────

local function validMoney(ent, moneyType, amount)
    amount = tonumber(amount)
    if not amount or amount < 0 then return nil end
    if ent.PlayerData.money[moneyType] == nil then return nil end
    return amount
end

exports('AddMoney', function(identifier, moneyType, amount, reason)
    local ent = resolve(identifier)
    if not ent then return false end
    if ent.Offline then
        amount = validMoney(ent, moneyType, amount)
        if not amount then return false end
        ent.PlayerData.money[moneyType] = ent.PlayerData.money[moneyType] + amount
        saveOffline(ent.PlayerData)
        return true
    end
    return ent.Functions.AddMoney(moneyType, amount, reason) or false
end)

exports('RemoveMoney', function(identifier, moneyType, amount, reason)
    local ent = resolve(identifier)
    if not ent then return false end
    if ent.Offline then
        amount = validMoney(ent, moneyType, amount)
        if not amount then return false end
        local rules = uq:GetCoreObject({ 'Config' }).Config.Money
        local balance = ent.PlayerData.money[moneyType] - amount
        for _, noMinus in ipairs(rules.DontAllowMinus or {}) do
            if noMinus == moneyType and balance < 0 then return false end
        end
        if balance < (rules.MinusLimit or 0) then return false end
        ent.PlayerData.money[moneyType] = balance
        saveOffline(ent.PlayerData)
        return true
    end
    return ent.Functions.RemoveMoney(moneyType, amount, reason) or false
end)

exports('SetMoney', function(identifier, moneyType, amount, reason)
    local ent = resolve(identifier)
    if not ent then return false end
    if ent.Offline then
        amount = validMoney(ent, moneyType, amount)
        if not amount then return false end
        ent.PlayerData.money[moneyType] = amount
        saveOffline(ent.PlayerData)
        return true
    end
    return ent.Functions.SetMoney(moneyType, amount, reason) or false
end)

exports('GetMoney', function(identifier, moneyType)
    local ent = resolve(identifier)
    if not ent then return false end
    return ent.PlayerData.money[moneyType] or false
end)

-- ───────────────────────────── search ───────────────────────────────────────

local searchColumns = { citizenid = true, license = true, name = true, cid = true }
local searchCharinfo = { firstname = true, lastname = true, phone = true, account = true, birthdate = true, nationality = true }

exports('SearchPlayers', function(filters)
    local where, args = {}, {}
    for key, value in pairs(filters or {}) do
        if searchColumns[key] then
            where[#where + 1] = ('`%s` = ?'):format(key)
            args[#args + 1] = value
        elseif searchCharinfo[key] then
            where[#where + 1] = ('JSON_UNQUOTE(JSON_EXTRACT(charinfo, \'$.%s\')) = ?'):format(key)
            args[#args + 1] = value
        end
    end
    if #where == 0 then return {} end
    local rows = MySQL.query.await(('SELECT citizenid FROM players WHERE %s LIMIT 50'):format(table.concat(where, ' AND ')), args)
    local out = {}
    for i = 1, #(rows or {}) do
        local online = GetPlayerByCitizenId(rows[i].citizenid)
        local player = online or GetOfflinePlayer(rows[i].citizenid)
        if player then out[#out + 1] = player end
    end
    return out
end)

-- ───────────────────────────── events (uq-core -> Qbox names) ───────────────

local last = {}

local function deepCopy(value)
    if type(value) ~= 'table' then return value end
    local copy = {}
    for k, v in pairs(value) do copy[k] = deepCopy(v) end
    return copy
end

local function groupKey(group)
    return group and ('%s:%s'):format(group.name, group.grade and group.grade.level or 0) or ''
end

local function sameValue(a, b)
    if type(a) == 'table' or type(b) == 'table' then
        return json.encode(a) == json.encode(b)
    end
    return a == b
end

AddEventHandler('UQCore:Server:PlayerLoaded', function(player)
    local pd = player and player.PlayerData
    if not pd or not pd.source then return end
    last[pd.source] = { job = groupKey(pd.job), gang = groupKey(pd.gang), meta = deepCopy(pd.metadata) or {} }
end)

AddEventHandler('UQCore:Server:OnPlayerUpdated', function(src, key, val)
    local state = last[src]
    if key == 'all' then
        last[src] = { job = groupKey(val.job), gang = groupKey(val.gang), meta = deepCopy(val.metadata) or {} }
        return
    end
    if not state then
        local raw = rawPlayer(src)
        if not raw then return end
        local pd = raw.PlayerData
        state = { job = groupKey(pd.job), gang = groupKey(pd.gang), meta = deepCopy(pd.metadata) or {} }
        last[src] = state
        return
    end

    if key == 'job' or key == 'gang' then
        local current = groupKey(val)
        if state[key] ~= current then
            state[key] = current
            local level = val.grade and val.grade.level or 0
            TriggerEvent('qbx_core:server:onGroupUpdate', src, val.name, level)
            TriggerClientEvent('qbx_core:client:onGroupUpdate', src, val.name, level)
        end
    elseif key == 'metadata' and type(val) == 'table' then
        local old = state.meta
        state.meta = deepCopy(val)
        for name, value in pairs(val) do
            if not sameValue(old[name], value) then
                TriggerEvent('qbx_core:server:onSetMetaData', name, old[name], value, src)
                TriggerClientEvent('qbx_core:client:onSetMetaData', src, name, old[name], value)
            end
        end
    end
end)

AddEventHandler('UQCore:Server:OnPlayerUnload', function(src)
    last[src] = nil
    TriggerEvent('qbx_core:server:playerLoggedOut', src)
    TriggerClientEvent('qbx_core:client:playerLoggedOut', src)
end)

AddEventHandler('playerDropped', function()
    last[source] = nil
end)

print(('^2[qbx_core]^7 UniqCore bridge started (Qbox API on top of uq-core %s)'):format(uq:GetCoreVersion() or '?'))
