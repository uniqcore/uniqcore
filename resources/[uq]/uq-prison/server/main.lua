local UQCore = exports['uq-core']:GetCoreObject({ 'Functions' })
local sharedItems = exports['uq-core']:GetShared('Items')
local GotItems = {}
local AlarmActivated = false

-- Jail time is kept on the server. The client only displays it (prison:client:SyncJailTime).
-- It is set by police:server:JailPlayer / the /unjail command, counts down below, and can be
-- shortened by prison jobs (prison:server:JobDone). A client can no longer set its own time.

local JailPaid = {}   -- citizenid -> true once the jail starter cash was handed out this sentence
local lastJobDone = {}

local function getJailTime(Player)
    return tonumber(Player.PlayerData.metadata.injail) or 0
end

local function isInsidePrison(src, margin)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    local middle = vec2(Config.Locations['middle'].x, Config.Locations['middle'].y)
    return #(coords.xy - middle) < (200 - (margin or 0))
end

local function endSentence(Player, src)
    Player.SetMetaData('injail', 0)
    JailPaid[Player.PlayerData.citizenid] = nil
    GotItems[src] = nil
end

RegisterNetEvent('prison:server:SetJailStatus', function(clientTime)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local serverTime = getJailTime(Player)
    if serverTime > 0 then
        -- the client value is ignored; only make sure a jailed player has no job
        if Player.PlayerData.job.name ~= 'unemployed' then
            Player.SetJob('unemployed')
            TriggerClientEvent('UQCore:Notify', src, Lang:t('info.lost_job'))
        end
        -- the one thing a client may still report: it walked out of the prison (escape).
        -- Accepted only if the server sees the player well outside the prison grounds.
        if tonumber(clientTime) == 0 and not isInsidePrison(src, 20) then
            endSentence(Player, src)
        end
    else
        endSentence(Player, src)
    end
end)

-- Authoritative countdown: one minute per minute, only for players that are online
CreateThread(function()
    while true do
        Wait(60000)
        for _, id in pairs(UQCore.Functions.GetPlayers()) do
            local Player = exports['uq-core']:GetPlayer(id)
            if Player then
                local remaining = getJailTime(Player)
                if remaining > 0 then
                    remaining = remaining - 1
                    Player.SetMetaData('injail', remaining)
                    if remaining <= 0 then JailPaid[Player.PlayerData.citizenid] = nil end
                    TriggerClientEvent('prison:client:SyncJailTime', id, remaining)
                end
            end
        end
    end
end)

-- Time cut for finishing a prison job. The server rolls the chance and the amount.
RegisterNetEvent('prison:server:JobDone', function()
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local remaining = getJailTime(Player)
    if remaining <= 0 or not isInsidePrison(src) then return end
    local now = GetGameTimer()
    if lastJobDone[src] and now - lastJobDone[src] < 8000 then return end
    lastJobDone[src] = now
    if math.random(1, 100) > 50 then return end
    remaining = math.max(remaining - math.random(1, 2), 0)
    Player.SetMetaData('injail', remaining)
    if remaining <= 0 then JailPaid[Player.PlayerData.citizenid] = nil end
    TriggerClientEvent('UQCore:Notify', src, Lang:t('success.time_cut'))
    TriggerClientEvent('prison:client:SyncJailTime', src, remaining)
end)

AddEventHandler('playerDropped', function()
    lastJobDone[source] = nil
end)

RegisterNetEvent('prison:server:SaveJailItems', function()
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    if (Player.PlayerData.metadata.injail or 0) <= 0 then return end
    local citizenid = Player.PlayerData.citizenid
    if JailPaid[citizenid] then return end -- an empty inventory used to re-trigger the $80 on every call
    if not Player.PlayerData.metadata['jailitems'] or table.type(Player.PlayerData.metadata['jailitems']) == 'empty' then
        JailPaid[citizenid] = true
        Player.SetMetaData('jailitems', Player.PlayerData.items)
        Player.AddMoney('cash', 80, 'jail money')
        Wait(2000)
        Player.ClearInventory()
    end
end)

RegisterNetEvent('prison:server:GiveJailItems', function(escaped)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local jailitems = Player.PlayerData.metadata['jailitems']
    if type(jailitems) ~= 'table' or table.type(jailitems) == 'empty' then return end
    if escaped then
        -- an escape only counts if the player is really outside the prison
        if isInsidePrison(src, 20) then return end
        Player.SetMetaData('jailitems', {})
        return
    end
    -- normal release: only once the server-side sentence is over
    if getJailTime(Player) > 0 then return end
    for _, v in pairs(jailitems) do
        exports['uq-inventory']:AddItem(src, v.name, v.amount, false, v.info, 'prison:server:GiveJailItems')
    end
    Player.SetMetaData('jailitems', {})
end)

RegisterNetEvent('prison:server:ResetJailItems', function()
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    Player.SetMetaData('jailitems', {})
end)

RegisterNetEvent('prison:server:SecurityLockdown', function()
    TriggerClientEvent('prison:client:SetLockDown', -1, true)
    for _, v in pairs(UQCore.Functions.GetPlayers()) do
        local Player = exports['uq-core']:GetPlayer(v)
        if Player then
            if Player.PlayerData.job.name == 'police' and Player.PlayerData.job.onduty then
                TriggerClientEvent('prison:client:PrisonBreakAlert', v)
            end
        end
    end
end)

RegisterNetEvent('prison:server:SetGateHit', function(key)
    TriggerClientEvent('prison:client:SetGateHit', -1, key, true)
    if math.random(1, 100) <= 50 then
        for _, v in pairs(UQCore.Functions.GetPlayers()) do
            local Player = exports['uq-core']:GetPlayer(v)
            if Player then
                if Player.PlayerData.job.name == 'police' and Player.PlayerData.job.onduty then
                    TriggerClientEvent('prison:client:PrisonBreakAlert', v)
                end
            end
        end
    end
end)

RegisterNetEvent('prison:server:CheckRecordStatus', function()
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local CriminalRecord = Player.PlayerData.metadata['criminalrecord']
    local currentDate = os.date('*t')

    if (CriminalRecord['date'].month + 1) == 13 then
        CriminalRecord['date'].month = 0
    end

    if CriminalRecord['hasRecord'] then
        if currentDate.month == (CriminalRecord['date'].month + 1) or currentDate.day == (CriminalRecord['date'].day - 1) then
            CriminalRecord['hasRecord'] = false
            CriminalRecord['date'] = nil
        end
    end
end)

RegisterNetEvent('prison:server:JailAlarm', function()
    if AlarmActivated then return end
    local playerPed = GetPlayerPed(source)
    local coords = GetEntityCoords(playerPed)
    local middle = vec2(Config.Locations['middle'].x, Config.Locations['middle'].y)
    if #(coords.xy - middle) < 200 then return error('"prison:server:JailAlarm" triggered whilst the player was too close to the prison, cancelled event') end
    TriggerClientEvent('prison:client:JailAlarm', -1, true)
    SetTimeout(5 * 60000, function()
        TriggerClientEvent('prison:client:JailAlarm', -1, false)
    end)
end)

RegisterNetEvent('prison:server:CheckChance', function()
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player or Player.PlayerData.metadata.injail == 0 or GotItems[src] then return end
    local chance = math.random(100)
    local odd = math.random(100)
    if chance ~= odd then return end
    if not exports['uq-inventory']:AddItem(src, 'phone', 1, false, false, 'prison:server:CheckChance') then return end
    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems['phone'], 'add')
    TriggerClientEvent('UQCore:Notify', src, Lang:t('success.found_phone'), 'success')
    GotItems[src] = true
end)

UQCore.Functions.CreateCallback('prison:server:IsAlarmActive', function(_, cb)
    cb(AlarmActivated)
end)
