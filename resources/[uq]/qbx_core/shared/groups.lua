--[[
    UniqCore <-> Qbox bridge: shared helpers (client + server)

    UniqCore keeps ONE job and ONE gang per player (QBCore model) and its shared tables use
    string grade keys ('0', '1', ...). Qbox uses integer grade keys and multi-group players
    (PlayerData.jobs / PlayerData.gangs). This file converts between the two models.

    Extra (non-primary) groups are stored in the character metadata under `uq_groups`:
        metadata.uq_groups = { jobs = { police = 2 }, gangs = { ballas = 0 } }
    The primary job / gang is always counted as a member too.
]]

UQBridge = UQBridge or {}
local B = UQBridge

B.DEFAULT_JOB = 'unemployed'
B.DEFAULT_GANG = 'none'

--- Converts uq-core Shared.Jobs / Shared.Gangs ('0' grade keys) to Qbox format (0 grade keys).
---@param src table?
---@return table
function B.convertGroups(src)
    local out = {}
    for name, group in pairs(src or {}) do
        local converted = {
            label = group.label,
            type = group.type,
            defaultDuty = group.defaultDuty,
            offDutyPay = group.offDutyPay,
            grades = {},
        }
        for level, grade in pairs(group.grades or {}) do
            local n = tonumber(level)
            if n then
                converted.grades[n] = {
                    name = grade.name,
                    payment = grade.payment,
                    isboss = grade.isboss or false,
                    bankAuth = grade.bankAuth or grade.isboss or false,
                }
            end
        end
        out[name] = converted
    end
    return out
end

local function metaGroups(pd)
    local m = pd and pd.metadata and pd.metadata.uq_groups
    if type(m) ~= 'table' then return {}, {} end
    return type(m.jobs) == 'table' and m.jobs or {}, type(m.gangs) == 'table' and m.gangs or {}
end

--- Returns two maps (name -> grade level): all jobs and all gangs of the player.
---@param pd table PlayerData
---@return table jobs, table gangs
function B.getPlayerGroups(pd)
    local jobs, gangs = {}, {}
    local mj, mg = metaGroups(pd)
    for name, level in pairs(mj) do jobs[name] = tonumber(level) or 0 end
    for name, level in pairs(mg) do gangs[name] = tonumber(level) or 0 end
    if pd.job and pd.job.name and pd.job.name ~= B.DEFAULT_JOB then
        jobs[pd.job.name] = pd.job.grade and tonumber(pd.job.grade.level) or 0
    end
    if pd.gang and pd.gang.name and pd.gang.name ~= B.DEFAULT_GANG then
        gangs[pd.gang.name] = pd.gang.grade and tonumber(pd.gang.grade.level) or 0
    end
    return jobs, gangs
end

--- Merged map of every group (jobs first) -> grade level (Qbox GetGroups).
---@param pd table
---@return table<string, integer>
function B.getGroups(pd)
    local jobs, gangs = B.getPlayerGroups(pd)
    local groups = {}
    for name, level in pairs(jobs) do groups[name] = level end
    for name, level in pairs(gangs) do
        if groups[name] == nil then groups[name] = level end
    end
    return groups
end

--- Qbox HasPlayerGotGroup (the original is MIT licensed, from ox_target).
---@param filter string|string[]|table<string, integer>
---@param pd table PlayerData
---@param primary? boolean only the primary job / gang
---@return boolean
function B.hasPlayerGotGroup(filter, pd, primary)
    if not filter or not pd then return false end
    local groups = not primary and B.getGroups(pd) or nil
    local jobName = pd.job and pd.job.name
    local jobLevel = pd.job and pd.job.grade and tonumber(pd.job.grade.level) or 0
    local gangName = pd.gang and pd.gang.name
    local gangLevel = pd.gang and pd.gang.grade and tonumber(pd.gang.grade.level) or 0
    local kind = type(filter)

    if kind == 'string' then
        return jobName == filter or gangName == filter
            or (groups and groups[filter] ~= nil) or pd.citizenid == filter or false
    elseif kind == 'table' then
        if table.type(filter) == 'hash' then
            for name, grade in pairs(filter) do
                local group = groups and groups[name]
                if (jobName == name and grade <= jobLevel)
                    or (gangName == name and grade <= gangLevel)
                    or (group and grade <= group)
                    or pd.citizenid == name then
                    return true
                end
            end
        else
            for i = 1, #filter do
                local name = filter[i]
                if jobName == name or gangName == name
                    or (groups and groups[name] ~= nil) or pd.citizenid == name then
                    return true
                end
            end
        end
    end
    return false
end

--- Adds the Qbox-only fields to a uq-core PlayerData table (in place).
---@param pd table?
---@return table?
function B.enrich(pd)
    if type(pd) ~= 'table' then return pd end
    local job, gang = pd.job, pd.gang
    if job then
        local grade = job.grade or {}
        job.isboss = job.isboss or grade.isboss or false
        job.payment = job.payment or grade.payment or 0
        job.bankAuth = job.bankAuth or job.isboss or false
    end
    if gang then
        local grade = gang.grade or {}
        gang.isboss = gang.isboss or grade.isboss or false
        gang.bankAuth = gang.bankAuth or gang.isboss or false
    end
    pd.jobs, pd.gangs = B.getPlayerGroups(pd)
    return pd
end
