local UQCore = exports['uq-core']:GetCoreObject({ 'Functions', 'Shared', 'Commands' })
local availableJobs = Config.AvailableJobs

-- Exports

local function AddCityJob(jobName, toCH)
    if availableJobs[jobName] then return false, 'already added' end
    availableJobs[jobName] = {
        ['label'] = toCH.label,
        ['isManaged'] = toCH.isManaged
    }
    return true, 'success'
end

exports('AddCityJob', AddCityJob)

-- Functions

local function giveStarterItems()
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return end
    for _, v in pairs(UQCore.Shared.StarterItems) do
        local info = {}
        if v.item == 'id_card' then
            info.citizenid = Player.PlayerData.citizenid
            info.firstname = Player.PlayerData.charinfo.firstname
            info.lastname = Player.PlayerData.charinfo.lastname
            info.birthdate = Player.PlayerData.charinfo.birthdate
            info.gender = Player.PlayerData.charinfo.gender
            info.nationality = Player.PlayerData.charinfo.nationality
        elseif v.item == 'driver_license' then
            info.firstname = Player.PlayerData.charinfo.firstname
            info.lastname = Player.PlayerData.charinfo.lastname
            info.birthdate = Player.PlayerData.charinfo.birthdate
            info.type = 'Class C Driver License'
        end
        exports['uq-inventory']:AddItem(source, v.item, 1, false, info, 'uq-cityhall:giveStarterItems')
    end
end

-- Callbacks

UQCore.Functions.CreateCallback('uq-cityhall:server:receiveJobs', function(_, cb)
    cb(availableJobs)
end)

UQCore.Functions.CreateCallback('uq-cityhall:server:getIdentityData', function(source, cb, hallId)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return cb({}) end

    local licensesMeta = Player.PlayerData.metadata['licences']
    local availableLicenses = {}

    for license, data in pairs(Config.Cityhalls[hallId].licenses) do
        if not data.metadata or licensesMeta[data.metadata] then
            availableLicenses[license] = data
        end
    end

    cb(availableLicenses)
end)

-- Events

RegisterNetEvent('uq-cityhall:server:requestId', function(item, hall)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local hallData = Config.Cityhalls[hall]
    local itemInfo = hallData and hallData.licenses and hallData.licenses[item]
    if not itemInfo then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - hallData.coords) > 20.0 then return end
    if not Player.RemoveMoney('cash', itemInfo.cost, 'cityhall id') then return TriggerClientEvent('UQCore:Notify', src, ('You don\'t have enough money on you, you need %s cash'):format(itemInfo.cost), 'error') end
    local info = {}
    if item == 'id_card' then
        info.citizenid = Player.PlayerData.citizenid
        info.firstname = Player.PlayerData.charinfo.firstname
        info.lastname = Player.PlayerData.charinfo.lastname
        info.birthdate = Player.PlayerData.charinfo.birthdate
        info.gender = Player.PlayerData.charinfo.gender
        info.nationality = Player.PlayerData.charinfo.nationality
    elseif item == 'driver_license' then
        info.firstname = Player.PlayerData.charinfo.firstname
        info.lastname = Player.PlayerData.charinfo.lastname
        info.birthdate = Player.PlayerData.charinfo.birthdate
        info.type = 'Class C Driver License'
    elseif item == 'weaponlicense' then
        info.firstname = Player.PlayerData.charinfo.firstname
        info.lastname = Player.PlayerData.charinfo.lastname
        info.birthdate = Player.PlayerData.charinfo.birthdate
    else
        return false
    end
    if not exports['uq-inventory']:AddItem(source, item, 1, false, info, 'uq-cityhall:server:requestId') then return end
    TriggerClientEvent('uq-inventory:client:ItemBox', src, UQCore.Shared.Items[item], 'add')
end)

RegisterNetEvent('uq-cityhall:server:sendDriverTest', function(instructors)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    for i = 1, #instructors do
        local citizenid = instructors[i]
        local SchoolPlayer = UQCore.Functions.GetPlayerByCitizenId(citizenid)
        if SchoolPlayer then
            TriggerClientEvent('uq-cityhall:client:sendDriverEmail', SchoolPlayer.PlayerData.source, Player.PlayerData.charinfo)
        else
            local mailData = {
                sender = 'Township',
                subject = 'Driving lessons request',
                message = 'Hello,<br><br>We have just received a message that someone wants to take driving lessons.<br>If you are willing to teach, please contact them:<br>Name: <strong>' .. Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname .. '<br />Phone Number: <strong>' .. Player.PlayerData.charinfo.phone .. '</strong><br><br>Kind regards,<br>Township Los Santos',
                button = {}
            }
            exports['uq-phone']:sendNewMailToOffline(citizenid, mailData)
        end
    end
    TriggerClientEvent('UQCore:Notify', src, 'An email has been sent to driving schools, and you will be contacted automatically', 'success', 5000)
end)

RegisterNetEvent('uq-cityhall:server:ApplyJob', function(job, _)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local ped = GetPlayerPed(src)
    local pedCoords = GetEntityCoords(ped)

    local data = {
        ['src'] = src,
        ['job'] = job
    }
    local atCityhall = false
    for _, hall in pairs(Config.Cityhalls) do
        if #(pedCoords - hall.coords) < 20.0 then
            atCityhall = true
            break
        end
    end
    if not atCityhall or type(job) ~= 'string' or not availableJobs[job] then
        return false
    end
    local JobInfo = UQCore.Shared.Jobs[job]
    Player.SetJob(data.job)
    TriggerClientEvent('UQCore:Notify', data.src, Lang:t('info.new_job', { job = JobInfo.label }))
end)

RegisterNetEvent('uq-cityhall:server:getIDs', giveStarterItems)

-- Commands

UQCore.Commands.Add('drivinglicense', 'Give a drivers license to someone', { { 'id', 'ID of a person' } }, true, function(source, args)
    local Player = exports['uq-core']:GetPlayer(source)
    local SearchedPlayer = exports['uq-core']:GetPlayer(tonumber(args[1]))
    if SearchedPlayer then
        if not SearchedPlayer.PlayerData.metadata['licences']['driver'] then
            for i = 1, #Config.DrivingSchools do
                for id = 1, #Config.DrivingSchools[i].instructors do
                    if Config.DrivingSchools[i].instructors[id] == Player.PlayerData.citizenid then
                        SearchedPlayer.PlayerData.metadata['licences']['driver'] = true
                        SearchedPlayer.Functions.SetMetaData('licences', SearchedPlayer.PlayerData.metadata['licences'])
                        TriggerClientEvent('UQCore:Notify', SearchedPlayer.PlayerData.source, 'You have passed! Pick up your drivers license at the town hall', 'success', 5000)
                        TriggerClientEvent('UQCore:Notify', source, ('Player with ID %s has been granted access to a driving license'):format(SearchedPlayer.PlayerData.source), 'success', 5000)
                        break
                    end
                end
            end
        else
            TriggerClientEvent('UQCore:Notify', source, "Can't give permission for a drivers license, this person already has permission", 'error')
        end
    else
        TriggerClientEvent('UQCore:Notify', source, 'Player Not Online', 'error')
    end
end)
