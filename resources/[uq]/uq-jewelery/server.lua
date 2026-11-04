local UQCore = exports['uq-core']:GetCoreObject({ 'Functions' })
local sharedItems = exports['uq-core']:GetShared('Items')
local timeOut = false

local cachedPoliceAmount = {}
local flags = {}

-- Callback

UQCore.Functions.CreateCallback('uq-jewellery:server:getCops', function(source, cb)
    local amount = 0
    for _, v in pairs(UQCore.Functions.GetQBPlayers()) do
        if (v.PlayerData.job.name == 'police' or v.PlayerData.job.type == 'leo') and v.PlayerData.job.onduty then
            amount = amount + 1
        end
    end
    cachedPoliceAmount[source] = amount
    cb(amount)
end)

UQCore.Functions.CreateCallback('uq-jewellery:server:getVitrineState', function(_, cb)
    cb(Config.Locations)
end)

-- Functions

local function exploitBan(id, reason)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        {
            GetPlayerName(id),
            UQCore.Functions.GetIdentifier(id, 'license'),
            UQCore.Functions.GetIdentifier(id, 'discord'),
            UQCore.Functions.GetIdentifier(id, 'ip'),
            reason,
            2147483647,
            'uq-jewelery'
        })
    TriggerEvent('uq-log:server:CreateLog', 'jewelery', 'Player Banned', 'red',
        string.format('%s was banned by %s for %s', GetPlayerName(id), 'uq-jewelery', reason), true)
    DropPlayer(id, 'You were permanently banned by the server for: Exploiting')
end

local function getRewardBasedOnProbability(table)
    local random, probability = math.random(), 0

    for k, v in pairs(table) do
        probability = probability + v.probability
        if random <= probability then
            return k
        end
    end

    return math.random(#table)
end

-- Events

RegisterNetEvent('uq-jewellery:server:setVitrineState', function(stateType, state, k)
    if stateType == 'isBusy' and type(state) == 'boolean' and Config.Locations[k] then
        Config.Locations[k][stateType] = state
        TriggerClientEvent('uq-jewellery:client:setVitrineState', -1, stateType, state, k)
    end
end)

RegisterNetEvent('uq-jewellery:server:vitrineReward', function(vitrineIndex)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    local cheating = false
    if Config.Locations[vitrineIndex] == nil or Config.Locations[vitrineIndex].isOpened ~= false then
        exploitBan(src, 'Trying to trigger an exploitable event \"uq-jewellery:server:vitrineReward\"')
        return
    end
    if cachedPoliceAmount[source] == nil then
        DropPlayer(src, 'Exploiting')
        return
    end
    local plrPed = GetPlayerPed(src)
    local plrCoords = GetEntityCoords(plrPed)
    local vitrineCoords = Config.Locations[vitrineIndex].coords
    if cachedPoliceAmount[source] >= Config.RequiredCops then
        if plrPed then
            local dist = #(plrCoords - vitrineCoords)
            if dist <= 25.0 then
                Config.Locations[vitrineIndex]['isOpened'] = true
                Config.Locations[vitrineIndex]['isBusy'] = false
                TriggerClientEvent('uq-jewellery:client:setVitrineState', -1, 'isOpened', true, vitrineIndex)
                TriggerClientEvent('uq-jewellery:client:setVitrineState', -1, 'isBusy', false, vitrineIndex)
                local item = getRewardBasedOnProbability(Config.VitrineRewards)
                local amount = math.random(Config.VitrineRewards[item]['amount']['min'], Config.VitrineRewards[item]['amount']['max'])
                if exports['uq-inventory']:AddItem(src, Config.VitrineRewards[item]['item'], amount, false, false, 'uq-jewellery:server:vitrineReward') then
                    TriggerClientEvent('uq-inventory:client:ItemBox', src, sharedItems[Config.VitrineRewards[item]['item']], 'add')
                else
                    TriggerClientEvent('UQCore:Notify', src, Lang:t('error.to_much'), 'error')
                end
            else
                cheating = true
            end
        end
    else
        cheating = true
    end
    if cheating then
        local license = Player.PlayerData.license
        if flags[license] then
            flags[license] = flags[license] + 1
        else
            flags[license] = 1
        end
        if flags[license] >= 3 then
            exploitBan('Getting flagged many times from exploiting the \"uq-jewellery:server:vitrineReward\" event')
        else
            DropPlayer(src, 'Exploiting')
        end
    end
end)

RegisterNetEvent('uq-jewellery:server:setTimeout', function()
    if not timeOut then
        timeOut = true
        TriggerEvent('uq-scoreboard:server:SetActivityBusy', 'jewellery', true)
        Citizen.CreateThread(function()
            Citizen.Wait(Config.Timeout)

            for k, _ in pairs(Config.Locations) do
                Config.Locations[k]['isOpened'] = false
                TriggerClientEvent('uq-jewellery:client:setVitrineState', -1, 'isOpened', false, k)
                TriggerClientEvent('uq-jewellery:client:setAlertState', -1, false)
                TriggerEvent('uq-scoreboard:server:SetActivityBusy', 'jewellery', false)
            end
            timeOut = false
        end)
    end
end)
