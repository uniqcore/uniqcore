UQCore.Players            = {}
UQCore.Player             = {}
UQCore.PlayersByCitizenId = {}
local resourceName        = GetCurrentResourceName()

-- ─────────────────────────── Player class ───────────────────────────────────

local varargMethods       = {
    'GetPlayerData', 'UpdateClient', 'SetJob', 'SetGang', 'Notify', 'HasItem',
    'SetJobDuty', 'SetPlayerData', 'SetMetaData', 'GetMetaData',
    'AddRep', 'RemoveRep', 'GetRep', 'AddMoney', 'RemoveMoney', 'SetMoney', 'GetMoney',
    'AddMethod', 'AddField',
}
local noargMethods        = { 'GetName', 'Save', 'Logout' }

local function isCallable(value)
    if type(value) == 'function' then return true end
    if type(value) == 'table' and type(rawget(value, '__cfx_functionReference')) == 'string' then return true end
    local mt = getmetatable(value)
    return mt and type(mt.__call) == 'function'
end

local function buildMethodTable(player)
    local t = {}
    for _, name in ipairs(varargMethods) do
        local fn = player[name]
        t[name] = function(...) return fn(player, ...) end
    end
    for _, name in ipairs(noargMethods) do
        local fn = player[name]
        t[name] = function() return fn(player) end
    end
    return t
end

local Player   = {}
Player.__index = Player

function Player.new(PlayerData, Offline)
    local self                      = setmetatable({}, Player)
    self.PlayerData                 = PlayerData
    self.Offline                    = Offline or false
    self.Functions                  = buildMethodTable(self)
    self.Functions.UpdatePlayerData = self.Functions.UpdateClient
    return self
end

-- ─────────────────────────── instance methods ───────────────────────────────

function Player:GetPlayerData()
    return self.PlayerData
end

function Player:UpdateClient(key, val)
    if self.Offline then return end
    if key then
        TriggerEvent('UQCore:Server:OnPlayerUpdated', self.PlayerData.source, key, val)
        TriggerClientEvent('UQCore:Client:OnPlayerUpdated', self.PlayerData.source, key, val)
    else
        TriggerEvent('UQCore:Player:SetPlayerData', self.PlayerData)
        TriggerEvent('UQCore:Server:OnPlayerUpdated', self.PlayerData.source, 'all', self.PlayerData)
        TriggerClientEvent('UQCore:Client:OnPlayerUpdated', self.PlayerData.source, 'all', self.PlayerData)
    end
end

function Player:SetJob(job, grade)
    job   = job:lower()
    grade = grade or '0'
    if not UQCore.Shared.Jobs[job] then return false end
    self.PlayerData.job = {
        name   = job,
        label  = UQCore.Shared.Jobs[job].label,
        onduty = UQCore.Shared.Jobs[job].defaultDuty,
        type   = UQCore.Shared.Jobs[job].type or 'none',
        grade  = {
            name    = 'No Grades',
            level   = 0,
            payment = 30,
            isboss  = false,
        }
    }
    local gradeKey      = tostring(grade)
    local jobGradeInfo  = UQCore.Shared.Jobs[job].grades[gradeKey]
    if jobGradeInfo then
        self.PlayerData.job.grade.name    = jobGradeInfo.name
        self.PlayerData.job.grade.level   = tonumber(gradeKey)
        self.PlayerData.job.grade.payment = jobGradeInfo.payment
        self.PlayerData.job.grade.isboss  = jobGradeInfo.isboss or false
        self.PlayerData.job.isboss        = jobGradeInfo.isboss or false
    end
    if not self.Offline then
        self:UpdateClient('job', self.PlayerData.job)
    end
    return true
end

function Player:SetGang(gang, grade)
    gang  = gang:lower()
    grade = grade or '0'
    if not UQCore.Shared.Gangs[gang] then return false end
    self.PlayerData.gang = {
        name  = gang,
        label = UQCore.Shared.Gangs[gang].label,
        grade = {
            name   = 'No Grades',
            level  = 0,
            isboss = false,
        }
    }
    local gradeKey       = tostring(grade)
    local gangGradeInfo  = UQCore.Shared.Gangs[gang].grades[gradeKey]
    if gangGradeInfo then
        self.PlayerData.gang.grade.name   = gangGradeInfo.name
        self.PlayerData.gang.grade.level  = tonumber(gradeKey)
        self.PlayerData.gang.grade.isboss = gangGradeInfo.isboss or false
        self.PlayerData.gang.isboss       = gangGradeInfo.isboss or false
    end
    if not self.Offline then
        self:UpdateClient('gang', self.PlayerData.gang)
    end
    return true
end

function Player:Notify(text, notifyType, length)
    TriggerClientEvent('UQCore:Notify', self.PlayerData.source, text, notifyType, length)
end

function Player:HasItem(items, amount)
    return UQCore.Functions.HasItem(self.PlayerData.source, items, amount)
end

function Player:GetName()
    local charinfo = self.PlayerData.charinfo
    return charinfo.firstname .. ' ' .. charinfo.lastname
end

function Player:SetJobDuty(onDuty)
    self.PlayerData.job.onduty = not not onDuty
    if not self.Offline then
        self:UpdateClient('job', self.PlayerData.job)
    end
end

function Player:SetPlayerData(key, val)
    if not key or type(key) ~= 'string' then return end
    self.PlayerData[key] = val
    self:UpdateClient(key, val)
end

function Player:SetMetaData(meta, val)
    if not meta or type(meta) ~= 'string' then return end
    if meta == 'hunger' or meta == 'thirst' then
        val = math.min(100, math.max(0, val))
    end
    self.PlayerData.metadata[meta] = val
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:GetMetaData(meta)
    if not meta or type(meta) ~= 'string' then return end
    return self.PlayerData.metadata[meta]
end

function Player:AddRep(rep, amount)
    if not rep or not amount then return end
    local addAmount                      = tonumber(amount)
    local currentRep                     = self.PlayerData.metadata['rep'][rep] or 0
    self.PlayerData.metadata['rep'][rep] = currentRep + addAmount
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:RemoveRep(rep, amount)
    if not rep or not amount then return end
    local removeAmount                   = tonumber(amount)
    local currentRep                     = self.PlayerData.metadata['rep'][rep] or 0
    self.PlayerData.metadata['rep'][rep] = math.max(0, currentRep - removeAmount)
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:GetRep(rep)
    if not rep then return end
    return self.PlayerData.metadata['rep'][rep] or 0
end

function Player:AddMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount ~= amount or amount == math.huge or amount < 0 then return end
    if not self.PlayerData.money[moneytype] then return false end
    self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] + amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        local logExtra = amount > 100000
        TriggerEvent('uq-log:server:CreateLog', 'playermoney', 'AddMoney', 'lightgreen',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') added, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason, logExtra)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, amount, false)
        TriggerClientEvent('UQCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
        TriggerEvent('UQCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
    end
    return true
end

function Player:RemoveMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount ~= amount or amount == math.huge or amount < 0 then return end
    if not self.PlayerData.money[moneytype] then return false end
    for _, mtype in pairs(UQCore.Config.Money.DontAllowMinus) do
        if mtype == moneytype and (self.PlayerData.money[moneytype] - amount) < 0 then
            return false
        end
    end
    if self.PlayerData.money[moneytype] - amount < UQCore.Config.Money.MinusLimit then return false end
    self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] - amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        local logExtra = amount > 100000
        TriggerEvent('uq-log:server:CreateLog', 'playermoney', 'RemoveMoney', 'red',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') removed, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason, logExtra)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, amount, true)
        if moneytype == 'bank' then
            TriggerClientEvent('uq-phone:client:RemoveBankMoney', self.PlayerData.source, amount)
        end
        TriggerClientEvent('UQCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
        TriggerEvent('UQCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
    end
    return true
end

function Player:SetMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount ~= amount or amount == math.huge or amount < 0 then return false end
    if not self.PlayerData.money[moneytype] then return false end
    local difference = amount - self.PlayerData.money[moneytype]
    self.PlayerData.money[moneytype] = amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        TriggerEvent('uq-log:server:CreateLog', 'playermoney', 'SetMoney', 'green',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') set, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, math.abs(difference), difference < 0)
        TriggerClientEvent('UQCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
        TriggerEvent('UQCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
    end
    return true
end

function Player:GetMoney(moneytype)
    if not moneytype then return false end
    return self.PlayerData.money[moneytype:lower()]
end

function Player:Save()
    if self.Offline then
        UQCore.Player.SaveOffline(self.PlayerData)
    else
        UQCore.Player.Save(self.PlayerData.source)
    end
end

function Player:Logout()
    if self.Offline then return end
    UQCore.Player.Logout(self.PlayerData.source)
end

function Player:AddMethod(methodName, handler)
    if type(methodName) ~= 'string' or not isCallable(handler) then return false end
    self[methodName]           = handler
    self.Functions[methodName] = handler
    return true
end

function Player:AddField(fieldName, data)
    if type(fieldName) ~= 'string' or isCallable(data) then return false end
    self[fieldName] = data
    return true
end

-- ─────────────────────────── module-private helpers ─────────────────────────

local function decodePlayerFields(PlayerData)
    PlayerData.money    = json.decode(PlayerData.money)
    PlayerData.job      = json.decode(PlayerData.job)
    PlayerData.gang     = json.decode(PlayerData.gang)
    PlayerData.position = json.decode(PlayerData.position)
    PlayerData.metadata = json.decode(PlayerData.metadata)
    PlayerData.charinfo = json.decode(PlayerData.charinfo)
end

local function applyDefaults(playerData, defaults)
    for key, value in pairs(defaults) do
        if type(value) == 'function' then
            playerData[key] = playerData[key] or value()
        elseif type(value) == 'table' then
            playerData[key] = playerData[key] or {}
            applyDefaults(playerData[key], value)
        else
            playerData[key] = playerData[key] or value
        end
    end
end

-- ─────────────────────────── login / logout ─────────────────────────────────

function UQCore.Player.Login(source, citizenid, newData)
    if source and source ~= '' then
        if citizenid then
            local license    = UQCore.Functions.GetIdentifier(source, 'license')
            local PlayerData = MySQL.prepare.await('SELECT * FROM players where citizenid = ?', { citizenid })
            if PlayerData and license == PlayerData.license then
                decodePlayerFields(PlayerData)
                UQCore.Player.CheckPlayerData(source, PlayerData)
            else
                DropPlayer(source, Lang:t('info.exploit_dropped'))
                TriggerEvent('uq-log:server:CreateLog', 'anticheat', 'Anti-Cheat', 'white', GetPlayerName(source) .. ' Has Been Dropped For Character Joining Exploit', false)
                return false
            end
        else
            UQCore.Player.CheckPlayerData(source, newData)
        end
        return true
    else
        UQCore.ShowError(resourceName, 'ERROR UQCORE.PLAYER.LOGIN - NO SOURCE GIVEN!')
        return false
    end
end

function UQCore.Player.Logout(source)
    local player = UQCore.Players[source]
    if not player then return end
    player.Functions.Save()
    TriggerClientEvent('UQCore:Client:OnPlayerUnload', source)
    TriggerEvent('UQCore:Server:OnPlayerUnload', source)
    UQCore.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    UQCore.Players[source] = nil
end

-- ─────────────────────────── offline player lookups ─────────────────────────

function UQCore.Player.GetOfflinePlayer(citizenid)
    if not citizenid then return nil end
    local PlayerData = MySQL.prepare.await('SELECT * FROM players where citizenid = ?', { citizenid })
    if PlayerData then
        decodePlayerFields(PlayerData)
        return UQCore.Player.CheckPlayerData(nil, PlayerData)
    end
    return nil
end

function UQCore.Player.GetPlayerByLicense(license)
    if not license then return nil end
    local source = UQCore.Functions.GetSource(license)
    if source > 0 then
        return UQCore.Players[source]
    else
        return UQCore.Player.GetOfflinePlayerByLicense(license)
    end
end

function UQCore.Player.GetOfflinePlayerByLicense(license)
    if not license then return nil end
    local PlayerData = MySQL.prepare.await('SELECT * FROM players where license = ?', { license })
    if PlayerData then
        decodePlayerFields(PlayerData)
        return UQCore.Player.CheckPlayerData(nil, PlayerData)
    end
    return nil
end

-- ─────────────────────────── data validation / construction ─────────────────

function UQCore.Player.CheckPlayerData(source, PlayerData)
    PlayerData    = PlayerData or {}
    local Offline = not source

    if source then
        PlayerData.source  = source
        PlayerData.license = PlayerData.license or UQCore.Functions.GetIdentifier(source, 'license')
        PlayerData.name    = GetPlayerName(source)
    end

    local validatedJob = false
    if PlayerData.job and PlayerData.job.name ~= nil and PlayerData.job.grade and PlayerData.job.grade.level ~= nil then
        local jobInfo = UQCore.Shared.Jobs[PlayerData.job.name]
        if jobInfo then
            local jobGradeInfo = jobInfo.grades[tostring(PlayerData.job.grade.level)]
            if jobGradeInfo then
                PlayerData.job.label         = jobInfo.label
                PlayerData.job.grade.name    = jobGradeInfo.name
                PlayerData.job.grade.payment = jobGradeInfo.payment
                PlayerData.job.grade.isboss  = jobGradeInfo.isboss or false
                PlayerData.job.isboss        = jobGradeInfo.isboss or false
                validatedJob                 = true
            end
        end
    end

    if not validatedJob then PlayerData.job = nil end

    local validatedGang = false
    if PlayerData.gang and PlayerData.gang.name ~= nil and PlayerData.gang.grade and PlayerData.gang.grade.level ~= nil then
        local gangInfo = UQCore.Shared.Gangs[PlayerData.gang.name]
        if gangInfo then
            local gangGradeInfo = gangInfo.grades[tostring(PlayerData.gang.grade.level)]
            if gangGradeInfo then
                PlayerData.gang.label         = gangInfo.label
                PlayerData.gang.grade.name    = gangGradeInfo.name
                PlayerData.gang.grade.payment = gangGradeInfo.payment
                PlayerData.gang.grade.isboss  = gangGradeInfo.isboss or false
                PlayerData.gang.isboss        = gangGradeInfo.isboss or false
                validatedGang                 = true
            end
        end
    end

    if not validatedGang then PlayerData.gang = nil end

    applyDefaults(PlayerData, UQCore.Config.Player.PlayerDefaults)

    if PlayerData.job and UQCore.Shared.ForceJobDefaultDutyAtLogin then
        local jobInfo = UQCore.Shared.Jobs[PlayerData.job.name]
        if jobInfo then
            PlayerData.job.onduty = jobInfo.defaultDuty
        end
    end

    if not Offline and GetResourceState('uq-inventory') ~= 'missing' then
        PlayerData.items = exports['uq-inventory']:LoadInventory(PlayerData.source, PlayerData.citizenid)
    end

    return UQCore.Player.CreatePlayer(PlayerData, Offline)
end

function UQCore.Player.CreatePlayer(PlayerData, Offline)
    local player = Player.new(PlayerData, Offline)
    if Offline then return player end
    UQCore.Players[PlayerData.source]               = player
    UQCore.PlayersByCitizenId[PlayerData.citizenid] = player
    UQCore.Player.Save(PlayerData.source)
    TriggerEvent('UQCore:Server:PlayerLoaded', player)
    player:UpdateClient()
    return player
end

-- ─────────────────────────── runtime extension API ──────────────────────────

local function forEachPlayer(ids, fn)
    local idType = type(ids)
    if idType == 'number' then
        if ids == -1 then
            for _, v in pairs(UQCore.Players) do fn(v) end
        elseif UQCore.Players[ids] then
            fn(UQCore.Players[ids])
        end
    elseif idType == 'table' and table.type(ids) == 'array' then
        for i = 1, #ids do forEachPlayer(ids[i], fn) end
    end
end

function UQCore.Functions.AddPlayerMethod(ids, methodName, handler)
    forEachPlayer(ids, function(v) v:AddMethod(methodName, handler) end)
end

function UQCore.Functions.AddPlayerField(ids, fieldName, data)
    forEachPlayer(ids, function(v) v:AddField(fieldName, data) end)
end

-- ─────────────────────────── save / persistence ─────────────────────────────

function UQCore.Player.Save(source)
    local PlayerData = UQCore.Players[source] and UQCore.Players[source].PlayerData
    if PlayerData then
        -- The ped can already be gone while the player is dropping (or not spawned yet). In that case keep the last known
        -- position instead of saving 0,0,0 (which would put the character under the map on the next login).
        local pcoords = PlayerData.position
        local ped     = GetPlayerPed(source)
        if ped and ped ~= 0 then
            local coords = GetEntityCoords(ped)
            if coords.x ~= 0.0 or coords.y ~= 0.0 or coords.z ~= 0.0 then pcoords = coords end
        end
        MySQL.insert('INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata) VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata) ON DUPLICATE KEY UPDATE cid = :cid, name = :name, money = :money, charinfo = :charinfo, job = :job, gang = :gang, position = :position, metadata = :metadata', {
            citizenid = PlayerData.citizenid,
            cid       = tonumber(PlayerData.cid),
            license   = PlayerData.license,
            name      = PlayerData.name,
            money     = json.encode(PlayerData.money),
            charinfo  = json.encode(PlayerData.charinfo),
            job       = json.encode(PlayerData.job),
            gang      = json.encode(PlayerData.gang),
            position  = json.encode(pcoords),
            metadata  = json.encode(PlayerData.metadata)
        })
        if GetResourceState('uq-inventory') ~= 'missing' then exports['uq-inventory']:SaveInventory(source) end
        UQCore.ShowSuccess(resourceName, PlayerData.name .. ' PLAYER SAVED!')
    else
        UQCore.ShowError(resourceName, 'ERROR UQCORE.PLAYER.SAVE - PLAYERDATA IS EMPTY!')
    end
end

function UQCore.Player.SaveOffline(PlayerData)
    if PlayerData then
        MySQL.insert('INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata) VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata) ON DUPLICATE KEY UPDATE cid = :cid, name = :name, money = :money, charinfo = :charinfo, job = :job, gang = :gang, position = :position, metadata = :metadata', {
            citizenid = PlayerData.citizenid,
            cid       = tonumber(PlayerData.cid),
            license   = PlayerData.license,
            name      = PlayerData.name,
            money     = json.encode(PlayerData.money),
            charinfo  = json.encode(PlayerData.charinfo),
            job       = json.encode(PlayerData.job),
            gang      = json.encode(PlayerData.gang),
            position  = json.encode(PlayerData.position),
            metadata  = json.encode(PlayerData.metadata)
        })
        if GetResourceState('uq-inventory') ~= 'missing' then exports['uq-inventory']:SaveInventory(PlayerData, true) end
        UQCore.ShowSuccess(resourceName, PlayerData.name .. ' OFFLINE PLAYER SAVED!')
    else
        UQCore.ShowError(resourceName, 'ERROR UQCORE.PLAYER.SAVEOFFLINE - PLAYERDATA IS EMPTY!')
    end
end

-- ─────────────────────────── character deletion ─────────────────────────────

local playertables = {
    { table = 'players' },
    { table = 'apartments' },
    { table = 'bank_accounts' },
    { table = 'crypto_transactions' },
    { table = 'phone_invoices' },
    { table = 'phone_messages' },
    { table = 'playerskins' },
    { table = 'player_contacts' },
    { table = 'player_houses' },
    { table = 'player_mails' },
    { table = 'player_outfits' },
    { table = 'player_vehicles' },
    { table = 'phone_gallery' },
    { table = 'phone_tweets' },
    -- Only the personal account history. Rows of shared / job accounts also carry the citizenid of whoever made the
    -- transaction, and they must stay as the audit trail of that account.
    { table = 'bank_statements', extra = " AND account_name = 'checking'" },
}

local function buildDeleteQueries(citizenid)
    local queries = {}
    for i = 1, #playertables do
        local t = playertables[i]
        queries[i] = { query = ('DELETE FROM %s WHERE citizenid = ?%s'):format(t.table, t.extra or ''), values = { citizenid } }
    end
    return queries
end

function UQCore.Player.DeleteCharacter(source, citizenid)
    local license = UQCore.Functions.GetIdentifier(source, 'license')
    local result  = MySQL.scalar.await('SELECT license FROM players where citizenid = ?', { citizenid })
    if license == result then
        local playerName = GetPlayerName(source) or 'unknown' -- read now, the player may be gone when the query finishes
        MySQL.transaction(buildDeleteQueries(citizenid), function(result2)
            if result2 then
                TriggerEvent('uq-log:server:CreateLog', 'joinleave', 'Character Deleted', 'red',
                    '**' .. playerName .. '** ' .. license .. ' deleted **' .. citizenid .. '**..')
            else
                UQCore.ShowError(resourceName, 'DeleteCharacter failed for ' .. citizenid .. ' - the delete transaction was rolled back (is a table from the delete list missing in the database?)')
            end
        end)
    else
        DropPlayer(source, Lang:t('info.exploit_dropped'))
        TriggerEvent('uq-log:server:CreateLog', 'anticheat', 'Anti-Cheat', 'white', GetPlayerName(source) .. ' Has Been Dropped For Character Deletion Exploit', true)
    end
end

function UQCore.Player.ForceDeleteCharacter(citizenid)
    local result = MySQL.scalar.await('SELECT license FROM players where citizenid = ?', { citizenid })
    if not result then return end
    local existing = UQCore.Functions.GetPlayerByCitizenId(citizenid)
    if existing then
        local src = existing.PlayerData.source
        -- clear refs to prevent playerDropped from saving
        UQCore.Players[src] = nil
        UQCore.PlayersByCitizenId[citizenid] = nil
        DropPlayer(src, 'An admin deleted the character which you are currently using')
    end
    MySQL.transaction(buildDeleteQueries(citizenid), function(result2)
        if result2 then
            TriggerEvent('uq-log:server:CreateLog', 'joinleave', 'Character Force Deleted', 'red',
                'Character **' .. citizenid .. '** got deleted')
        else
            UQCore.ShowError(resourceName, 'ForceDeleteCharacter failed for ' .. citizenid .. ' - the delete transaction was rolled back (is a table from the delete list missing in the database?)')
        end
    end)
end

-- ─────────────────────────── unique ID generators ───────────────────────────

local function createUniqueId(generator, query, retries)
    retries = (retries or 0) + 1
    if retries > 100 then
        UQCore.ShowError(resourceName, 'createUniqueId: exceeded 100 retries')
        return nil
    end
    local value  = generator()
    local result = MySQL.prepare.await(query, { value })
    if result == 0 then return value end
    return createUniqueId(generator, query, retries)
end

function UQCore.Player.CreateCitizenId()
    return createUniqueId(
        function() return tostring(UQCore.Shared.RandomStr(3) .. UQCore.Shared.RandomInt(5)):upper() end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE citizenid = ?) AS uniqueCheck'
    )
end

function UQCore.Functions.CreateAccountNumber()
    return createUniqueId(
        function() return 'US0' .. math.random(1, 9) .. 'UQCore' .. math.random(1111, 9999) .. math.random(1111, 9999) .. math.random(11, 99) end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(charinfo, "$.account")) = ?) AS uniqueCheck'
    )
end

function UQCore.Functions.CreatePhoneNumber()
    return createUniqueId(
        function() return math.random(100, 999) .. math.random(1000000, 9999999) end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(charinfo, "$.phone")) = ?) AS uniqueCheck'
    )
end

function UQCore.Player.CreateFingerId()
    return createUniqueId(
        function() return tostring(UQCore.Shared.RandomStr(2) .. UQCore.Shared.RandomInt(3) .. UQCore.Shared.RandomStr(1) .. UQCore.Shared.RandomInt(2) .. UQCore.Shared.RandomStr(3) .. UQCore.Shared.RandomInt(4)) end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(metadata, "$.fingerprint")) = ?) AS uniqueCheck'
    )
end

function UQCore.Player.CreateWalletId()
    return createUniqueId(
        function() return 'UQ-' .. math.random(11111111, 99999999) end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(metadata, "$.walletid")) = ?) AS uniqueCheck'
    )
end

function UQCore.Player.CreateSerialNumber()
    return createUniqueId(
        function() return math.random(11111111, 99999999) end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(metadata, "$.phonedata.SerialNumber")) = ?) AS uniqueCheck'
    )
end

-- ─────────────────────────── export bridge ──────────────────────────────────

local function buildInterface(internalPlayer)
    if not internalPlayer then return nil end
    local iface, methods = {}, {}

    for methodName, handler in pairs(internalPlayer.Functions) do
        if isCallable(handler) then
            iface[methodName] = handler
            methods[methodName] = handler
        end
    end

    for fieldName, data in pairs(internalPlayer) do
        if fieldName ~= 'PlayerData' and fieldName ~= 'Functions' and fieldName ~= 'Offline' and not isCallable(data) then
            iface[fieldName] = data
        end
    end

    iface.PlayerData = internalPlayer.PlayerData
    iface.Functions = methods
    return iface
end

exports('GetPlayer', function(source)
    return buildInterface(UQCore.Players[tonumber(source)])
end)

exports('GetPlayerByCitizenId', function(citizenid)
    return buildInterface(UQCore.PlayersByCitizenId[citizenid])
end)

exports('GetOfflinePlayerByCitizenId', function(citizenid)
    return buildInterface(UQCore.Player.GetOfflinePlayer(citizenid))
end)

exports('GetPlayerByLicense', function(license)
    return buildInterface(UQCore.Player.GetPlayerByLicense(license))
end)

exports('GetOfflinePlayerByLicense', function(license)
    return buildInterface(UQCore.Player.GetOfflinePlayerByLicense(license))
end)

exports('AddPlayerMethod', function(ids, methodName, handler)
    UQCore.Functions.AddPlayerMethod(ids, methodName, handler)
end)

exports('AddPlayerField', function(ids, fieldName, data)
    UQCore.Functions.AddPlayerField(ids, fieldName, data)
end)

PaycheckInterval()
