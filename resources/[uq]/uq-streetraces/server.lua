local UQCore = exports['uq-core']:GetCoreObject({ 'Commands' })
local Races = {}

-- Functions

local function GetCreatedRace(identifier)
    for key in pairs(Races) do
        if Races[key] ~= nil and Races[key].creator == identifier and not Races[key].started then
            return key
        end
    end
    return 0
end

local function CancelRace(source)
    local RaceId = GetCreatedRace(source)
    local Player = exports['uq-core']:GetPlayer(source)
    if RaceId ~= 0 then
        for key in pairs(Races) do
            if Races[key] ~= nil and Races[key].creator == source then
                if not Races[key].started then
                    for _, iden in pairs(Races[key].joined) do
                        local xdPlayer = exports['uq-core']:GetPlayer(iden)
                        xdPlayer.Functions.AddMoney('cash', Races[key].amount, 'Race')
                        TriggerClientEvent('UQCore:Notify', xdPlayer.PlayerData.source, 'Race Has Ended, You Got Back ' .. Config.Currency .. Races[key].amount .. '', 'error')
                        TriggerClientEvent('uq-streetraces:StopRace', xdPlayer.PlayerData.source)
                    end
                else
                    TriggerClientEvent('UQCore:Notify', Player.PlayerData.source, 'The Race Has Already Started', 'error')
                end
                TriggerClientEvent('UQCore:Notify', source, 'Race Stopped!', 'error')
                Races[key] = nil
            end
        end
        TriggerClientEvent('uq-streetraces:SetRace', -1, Races)
    else
        TriggerClientEvent('UQCore:Notify', source, 'You Have Not Started A Race!', 'error')
    end
end

local function UpdateRaceInfo(race)
    for _, src in pairs(race.joined) do
        TriggerClientEvent('uq-streetraces:UpdateRaceInfo', src, #race.joined, race.pot)
    end
end

function RemoveFromRace(identifier)
    for key in pairs(Races) do
        if Races[key] ~= nil and not Races[key].started then
            for i, iden in pairs(Races[key].joined) do
                if iden == identifier then
                    table.remove(Races[key].joined, i)
                end
            end
        end
    end
end

local function GetJoinedRace(identifier)
    for key in pairs(Races) do
        if Races[key] ~= nil and not Races[key].started then
            for _, iden in pairs(Races[key].joined) do
                if iden == identifier then
                    return key
                end
            end
        end
    end
    return 0
end

-- Events

RegisterNetEvent('uq-streetraces:NewRace', function(RaceTable)
    local src = source
    local RaceId = math.random(1000, 9999)
    local xPlayer = exports['uq-core']:GetPlayer(src)
    if not xPlayer or type(RaceTable) ~= 'table' then return end
    local stake = tonumber(RaceTable.amount)
    if not stake or stake < Config.MinimumStake then return end
    RaceTable.amount = stake
    RaceTable.pot = stake
    RaceTable.joined = {}
    RaceTable.started = false
    RaceTable.paid = nil
    if xPlayer.Functions.RemoveMoney('cash', stake, 'streetrace-created') then
        Races[RaceId] = RaceTable
        Races[RaceId].creator = src
        Races[RaceId].joined[#Races[RaceId].joined + 1] = src
        TriggerClientEvent('uq-streetraces:SetRace', -1, Races)
        TriggerClientEvent('uq-streetraces:SetRaceId', src, RaceId)
        TriggerClientEvent('UQCore:Notify', src, 'You joined the race for ' .. Config.Currency .. Races[RaceId].amount .. '.', 'success')
        UpdateRaceInfo(Races[RaceId])
    else
        TriggerClientEvent('UQCore:Notify', src, 'You do not have ' .. Config.Currency .. RaceTable.amount .. '.', 'error')
    end
end)

RegisterNetEvent('uq-streetraces:RaceWon', function(RaceId)
    local src = source
    local xPlayer = exports['uq-core']:GetPlayer(src)
    local race = Races[RaceId]
    if not xPlayer or not race or not race.started or race.paid then return end
    local isParticipant = false
    for _, id in pairs(race.joined or {}) do
        if id == src then
            isParticipant = true
            break
        end
    end
    if not isParticipant then return end
    race.paid = true
    xPlayer.Functions.AddMoney('cash', race.pot, 'race-won')
    TriggerClientEvent('UQCore:Notify', src, 'You won the race and ' .. Config.Currency .. race.pot .. ',- recieved', 'success')
    TriggerClientEvent('uq-streetraces:SetRace', -1, Races)
    TriggerClientEvent('uq-streetraces:RaceDone', -1, RaceId, GetPlayerName(src))
end)

RegisterNetEvent('uq-streetraces:JoinRace', function(RaceId)
    local src = source
    local xPlayer = exports['uq-core']:GetPlayer(src)
    local zPlayer = exports['uq-core']:GetPlayer(Races[RaceId].creator)
    if zPlayer ~= nil then
        if xPlayer.Functions.RemoveMoney('cash', Races[RaceId].amount, 'streetrace-joined') then
            Races[RaceId].pot = Races[RaceId].pot + Races[RaceId].amount
            Races[RaceId].joined[#Races[RaceId].joined + 1] = src
            TriggerClientEvent('uq-streetraces:SetRace', -1, Races)
            TriggerClientEvent('uq-streetraces:SetRaceId', src, RaceId)
            TriggerClientEvent('UQCore:Notify', src, 'You joined the race', 'primary')
            TriggerClientEvent('UQCore:Notify', Races[RaceId].creator, GetPlayerName(src) .. ' Joined the race', 'primary')
            UpdateRaceInfo(Races[RaceId])
        else
            TriggerClientEvent('UQCore:Notify', src, 'You dont have enough cash', 'error')
        end
    else
        TriggerClientEvent('UQCore:Notify', src, 'The person wo made the race is offline!', 'error')
        Races[RaceId] = {}
    end
end)

-- Commands

UQCore.Commands.Add(Config.Commands.CreateRace, 'Start A Street Race', { { name = 'amount', help = 'The Stake Amount For The Race.' } }, false, function(source, args)
    local src = source
    local amount = tonumber(args[1])

    if not amount then return TriggerClientEvent('UQCore:Notify', src, 'Usage: /' .. Config.Commands.CreateRace .. ' [AMOUNT]', 'error') end
    if amount < Config.MinimumStake then
        return TriggerClientEvent('UQCore:Notify', src, 'The minimum stake is ' .. Config.Currency .. Config.MinimumStake, 'error')
    end
    if amount > Config.MaximumStake then
        return TriggerClientEvent('UQCore:Notify', src, 'The maximum stake is ' .. Config.Currency .. Config.MaximumStake, 'error')
    end


    if GetJoinedRace(src) == 0 then
        TriggerClientEvent('uq-streetraces:CreateRace', src, amount)
    else
        TriggerClientEvent('UQCore:Notify', src, 'You Are Already In A Race', 'error')
    end
end)

UQCore.Commands.Add(Config.Commands.CancelRace, 'Stop The Race You Created', {}, false, function(source, _)
    CancelRace(source)
end)

UQCore.Commands.Add(Config.Commands.QuitRace, 'Leave A Race', {}, false, function(source, _)
    local src = source
    local RaceId = GetJoinedRace(src)
    if RaceId ~= 0 then
        if GetCreatedRace(src) ~= RaceId then
            local xPlayer = exports['uq-core']:GetPlayer(src)
            xPlayer.Functions.AddMoney('cash', Races[RaceId].amount, 'Race Quit')

            Races[RaceId].pot = Races[RaceId].pot - Races[RaceId].amount
            TriggerClientEvent('uq-streetraces:SetRace', -1, Races)

            TriggerClientEvent('uq-streetraces:StopRace', src)
            RemoveFromRace(src)
            TriggerClientEvent('UQCore:Notify', src, 'You Have Stepped Out Of The Race!', 'error')
            UpdateRaceInfo(Races[RaceId])
        else
            TriggerClientEvent('UQCore:Notify', src, '/' .. Config.Commands.CancelRace .. ' To Stop The Race', 'error')
        end
    else
        TriggerClientEvent('UQCore:Notify', src, 'You Are Not In A Race ', 'error')
    end
end)

UQCore.Commands.Add(Config.Commands.StartRace, 'Start The Race', {}, false, function(source)
    local src = source
    local RaceId = GetCreatedRace(src)

    if RaceId ~= 0 then
        Races[RaceId].started = true
        TriggerClientEvent('uq-streetraces:SetRace', -1, Races)
        TriggerClientEvent('uq-streetraces:StartRace', -1, RaceId)
    else
        TriggerClientEvent('UQCore:Notify', src, 'You Have Not Started A Race', 'error')
    end
end)
