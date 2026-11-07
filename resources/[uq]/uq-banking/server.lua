local UQCore = exports['uq-core']:GetCoreObject({ 'Functions', 'Commands', 'Shared' })
local Accounts = {}
local Statements = {}

-- Functions

local function getPlayerAndCitizenId(playerId)
    local Player = exports['uq-core']:GetPlayer(playerId)
    if not Player then return nil, nil end
    return Player, Player.PlayerData.citizenid
end

-- Values below come from the client: never trust them as-is

-- Whole, finite, positive amount (or nil). allowZero lets 0 through (initial deposits).
local function validAmount(value, allowZero)
    local amount = tonumber(value)
    if not amount or amount ~= amount or amount == math.huge or amount == -math.huge then return nil end
    amount = math.floor(amount)
    if amount < (allowZero and 0 or 1) or amount > 2147483647 then return nil end
    return amount
end

local function validAccountName(name)
    if type(name) ~= 'string' then return nil end
    name = name:match('^%s*(.-)%s*$')
    if #name < 1 or #name > 32 or name == 'checking' then return nil end
    return name
end

-- Who may move money out of / into an account:
--   job / gang accounts: the boss of that exact job / gang
--   shared accounts: the owner or someone on the users list (exact match)
local function hasAccountAccess(Player, citizenid, accountName)
    local account = Accounts[accountName]
    if not account then return false end
    if account.account_type == 'job' then
        local job = Player.PlayerData.job
        return job.name == accountName and job.isboss == true
    elseif account.account_type == 'gang' then
        local gang = Player.PlayerData.gang
        return gang.name == accountName and gang.isboss == true
    end
    if account.citizenid == citizenid then return true end
    local users = account.users
    if type(users) == 'string' then users = json.decode(users) end
    if type(users) == 'table' then
        for _, id in pairs(users) do
            if id == citizenid then return true end
        end
    end
    return false
end

-- Daily ATM limit. The server cannot see map props, so "at a bank branch" is checked against Config.locations;
-- a withdrawal made anywhere else is treated as an ATM withdrawal and counts toward the daily limit.
local BANK_BRANCH_RADIUS = 12.0

local function isAtBankBranch(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    for i = 1, #Config.locations do
        if #(coords - Config.locations[i]) <= BANK_BRANCH_RADIUS then return true end
    end
    return false
end

local function getAtmUsage(Player)
    local today = os.date('%Y-%m-%d')
    local usage = Player.PlayerData.metadata and Player.PlayerData.metadata['atmwithdrawn']
    if type(usage) ~= 'table' or usage.day ~= today then return { day = today, total = 0 } end
    return usage
end

-- Returns true when the withdrawal is allowed (does not record it)
local function atmLimitAllows(src, Player, amount)
    if not Config.useDailyLimit or isAtBankBranch(src) then return true end
    return getAtmUsage(Player).total + amount <= Config.dailyLimit
end

local function recordAtmWithdrawal(src, Player, amount)
    if not Config.useDailyLimit or isAtBankBranch(src) then return end
    local usage = getAtmUsage(Player)
    usage.total = usage.total + amount
    Player.SetMetaData('atmwithdrawn', usage)
end

local function fail(cb, key)
    return cb({ success = false, message = Lang:t(key or 'error.error') })
end

local function cleanReason(reason, default)
    if type(reason) ~= 'string' or reason == '' then return default end
    return reason:sub(1, 120)
end

local function GetNumberOfAccounts(citizenid)
    local numberOfAccounts = 0
    for _, account in pairs(Accounts) do
        if account.citizenid == citizenid then
            numberOfAccounts = numberOfAccounts + 1
        end
    end
    return numberOfAccounts
end

-- Exported Functions

local function CreatePlayerAccount(playerId, accountName, accountBalance, accountUsers)
    local Player, citizenid = getPlayerAndCitizenId(playerId)
    if not Player or not citizenid then return false end

    if Accounts[accountName] then
        return false
    end

    Accounts[accountName] = {
        citizenid = citizenid,
        account_name = accountName,
        account_balance = accountBalance,
        account_type = 'shared',
        users = accountUsers
    }

    local insertSuccess = MySQL.insert.await('INSERT INTO bank_accounts (citizenid, account_name, account_balance, account_type, users) VALUES (?, ?, ?, ?, ?)', { citizenid, accountName, accountBalance, 'shared', accountUsers })
    return insertSuccess
end
exports('CreatePlayerAccount', CreatePlayerAccount)

local function CreateJobAccount(accountName, accountBalance)
    Accounts[accountName] = {
        account_name = accountName,
        account_balance = accountBalance,
        account_type = 'job'
    }
    local insertSuccess = MySQL.insert.await('INSERT INTO bank_accounts (account_name, account_balance, account_type) VALUES (?, ?, ?)', { accountName, accountBalance, 'job' })
    return insertSuccess
end
exports('CreateJobAccount', CreateJobAccount)

local function CreateGangAccount(accountName, accountBalance)
    Accounts[accountName] = {
        account_name = accountName,
        account_balance = accountBalance,
        account_type = 'gang'
    }
    local insertSuccess = MySQL.insert.await('INSERT INTO bank_accounts (account_name, account_balance, account_type) VALUES (?, ?, ?)', { accountName, accountBalance, 'gang' })
    return insertSuccess
end
exports('CreateGangAccount', CreateGangAccount)

local function CreateBankStatement(playerId, account, amount, reason, statementType, accountType)
    local Player, citizenid = getPlayerAndCitizenId(playerId)
    if not Player or not citizenid then return false end

    local newStatement = {
        citizenid = citizenid,
        amount = amount,
        reason = reason,
        date = os.time() * 1000,
        statement_type = statementType
    }
    if accountType == 'player' or accountType == 'shared' then
        if accountType == 'player' then account = 'checking' end
        if not Statements[citizenid] then Statements[citizenid] = {} end
        if not Statements[citizenid][account] then Statements[citizenid][account] = {} end
        Statements[citizenid][account][#Statements[citizenid][account] + 1] = newStatement
    else
        if not Statements[account] then Statements[account] = {} end
        Statements[account][#Statements[account] + 1] = newStatement
    end

    local insertSuccess = MySQL.insert.await('INSERT INTO bank_statements (citizenid, account_name, amount, reason, statement_type) VALUES (?, ?, ?, ?, ?)', { citizenid, account, amount, reason, statementType })
    if not insertSuccess then return false end
    return true
end
exports('CreateBankStatement', CreateBankStatement)

local function AddMoney(accountName, amount, reason)
    if not reason then reason = 'External Deposit' end
    local newStatement = {
        amount = amount,
        reason = reason,
        date = os.time() * 1000,
        statement_type = 'deposit'
    }
    if Accounts[accountName] then
        local accountToUpdate = Accounts[accountName]
        accountToUpdate.account_balance = accountToUpdate.account_balance + amount
        if not Statements[accountName] then Statements[accountName] = {} end
        Statements[accountName][#Statements[accountName] + 1] = newStatement
        MySQL.insert.await('INSERT INTO bank_statements (account_name, amount, reason, statement_type) VALUES (?, ?, ?, ?)', { accountName, amount, reason, 'deposit' })
        local updateSuccess = MySQL.update.await('UPDATE bank_accounts SET account_balance = account_balance + ? WHERE account_name = ?', { amount, accountName })
        return updateSuccess
    end
    return false
end
exports('AddMoney', AddMoney)
exports('AddGangMoney', AddMoney)

local function RemoveMoney(accountName, amount, reason)
    if not reason then reason = 'External Withdrawal' end
    local newStatement = {
        amount = amount,
        reason = reason,
        date = os.time() * 1000,
        statement_type = 'withdraw'
    }
    if Accounts[accountName] then
        local accountToUpdate = Accounts[accountName]
        accountToUpdate.account_balance = accountToUpdate.account_balance - amount
        if not Statements[accountName] then Statements[accountName] = {} end
        Statements[accountName][#Statements[accountName] + 1] = newStatement
        MySQL.insert.await('INSERT INTO bank_statements (account_name, amount, reason, statement_type) VALUES (?, ?, ?, ?)', { accountName, amount, reason, 'withdraw' })
        local updateSuccess = MySQL.update.await('UPDATE bank_accounts SET account_balance = account_balance - ? WHERE account_name = ?', { amount, accountName })
        return updateSuccess
    end
    return false
end
exports('RemoveMoney', RemoveMoney)
exports('RemoveGangMoney', RemoveMoney)

local function GetAccount(accountName)
    if Accounts[accountName] then
        return Accounts[accountName]
    end
    return nil
end
exports('GetAccount', GetAccount)
exports('GetGangAccount', GetAccount)

local function GetAccountBalance(accountName)
    local account = GetAccount(accountName)
    return account and account.account_balance or 0
end
exports('GetAccountBalance', GetAccountBalance)

-- Callbacks

UQCore.Functions.CreateCallback('uq-banking:server:openBank', function(source, cb)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return end
    local job = Player.PlayerData.job
    local gang = Player.PlayerData.gang
    local accounts = {}
    local statements = {}
    if job.name ~= 'unemployed' and not Accounts[job.name] then CreateJobAccount(job.name, 0) end
    if gang.name ~= 'none' and not Accounts[gang.name] then CreateGangAccount(gang.name, 0) end
    accounts[#accounts + 1] = { account_name = 'checking', account_type = 'checking', account_balance = Player.PlayerData.money.bank }
    statements['checking'] = Statements[citizenid] and Statements[citizenid]['checking'] or {}
    for accountName, accountInfo in pairs(Accounts) do
        if accountInfo.citizenid == citizenid then
            accounts[#accounts + 1] = accountInfo
            if Statements[accountName] then statements[accountName] = Statements[accountName] end
        end
        if accountInfo.users and string.find(accountInfo.users, citizenid) then
            accounts[#accounts + 1] = accountInfo
            if Statements[accountName] then statements[accountName] = Statements[accountName] end
        end
        if (accountName == job.name and job.isboss) or (accountName == gang.name and gang.isboss) then
            accounts[#accounts + 1] = accountInfo
            if Statements[accountName] then statements[accountName] = Statements[accountName] end
        end
    end
    cb(accounts, statements, Player.PlayerData)
end)

UQCore.Functions.CreateCallback('uq-banking:server:openATM', function(source, cb)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return end
    local bankCards = exports['uq-inventory']:GetItemsByName(src, 'bank_card') -- inventory method, not on Player API
    if not bankCards then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.card'), 'error') end
    local acceptablePins = {}
    for _, bankCard in ipairs(bankCards) do acceptablePins[#acceptablePins + 1] = bankCard.info.cardPin end
    local job = Player.PlayerData.job
    local gang = Player.PlayerData.gang
    local accounts = {}
    accounts[#accounts + 1] = { account_name = 'checking', account_type = 'checking', account_balance = Player.PlayerData.money.bank }
    for accountName, accountInfo in pairs(Accounts) do
        if accountInfo.citizenid == citizenid then
            accounts[#accounts + 1] = accountInfo
        end
        if accountInfo.users and string.find(accountInfo.users, citizenid) then
            accounts[#accounts + 1] = accountInfo
        end
        if (accountName == job.name and job.isboss) or (accountName == gang.name and gang.isboss) then
            accounts[#accounts + 1] = accountInfo
        end
    end
    cb(accounts, Player.PlayerData, acceptablePins)
end)

UQCore.Functions.CreateCallback('uq-banking:server:withdraw', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local accountName = data.accountName
    local withdrawAmount = validAmount(data.amount)
    if type(accountName) ~= 'string' or not withdrawAmount then return fail(cb) end
    local reason = cleanReason(data.reason, 'Bank Withdrawal')
    if not atmLimitAllows(src, Player, withdrawAmount) then return fail(cb, 'error.daily_limit') end
    if accountName == 'checking' then
        if Player.PlayerData.money.bank < withdrawAmount then return fail(cb, 'error.money') end
        if not Player.RemoveMoney('bank', withdrawAmount, 'bank withdrawal') then return fail(cb) end
        Player.AddMoney('cash', withdrawAmount, 'bank withdrawal')
        recordAtmWithdrawal(src, Player, withdrawAmount)
        if not CreateBankStatement(src, 'checking', withdrawAmount, reason, 'withdraw', 'player') then return fail(cb) end
        return cb({ success = true, message = Lang:t('success.withdraw') })
    end
    if not Accounts[accountName] then return fail(cb) end
    if not hasAccountAccess(Player, citizenid, accountName) then return fail(cb, 'error.access') end
    if GetAccountBalance(accountName) < withdrawAmount then return fail(cb, 'error.money') end
    if not RemoveMoney(accountName, withdrawAmount) then return fail(cb) end
    Player.AddMoney('cash', withdrawAmount, 'bank account: ' .. accountName .. ' withdrawal')
    recordAtmWithdrawal(src, Player, withdrawAmount)
    if not CreateBankStatement(src, accountName, withdrawAmount, reason, 'withdraw', Accounts[accountName].account_type) then return fail(cb) end
    cb({ success = true, message = Lang:t('success.withdraw') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:deposit', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local accountName = data.accountName
    local depositAmount = validAmount(data.amount)
    if type(accountName) ~= 'string' or not depositAmount then return fail(cb) end
    local reason = cleanReason(data.reason, 'Bank Deposit')
    if Player.PlayerData.money.cash < depositAmount then return fail(cb, 'error.money') end
    if accountName == 'checking' then
        if not Player.RemoveMoney('cash', depositAmount, 'bank deposit') then return fail(cb) end
        Player.AddMoney('bank', depositAmount, 'bank deposit')
        if not CreateBankStatement(src, 'checking', depositAmount, reason, 'deposit', 'player') then return fail(cb) end
        return cb({ success = true, message = Lang:t('success.deposit') })
    end
    if not Accounts[accountName] then return fail(cb) end
    if not hasAccountAccess(Player, citizenid, accountName) then return fail(cb, 'error.access') end
    if not Player.RemoveMoney('cash', depositAmount, 'bank account: ' .. accountName .. ' deposit') then return fail(cb) end
    if not AddMoney(accountName, depositAmount) then
        Player.AddMoney('cash', depositAmount, 'bank deposit refund')
        return fail(cb)
    end
    cb({ success = true, message = Lang:t('success.deposit') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:internalTransfer', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local fromAccountName = data.fromAccountName
    local toAccountName = data.toAccountName
    local transferAmount = validAmount(data.amount)
    if type(fromAccountName) ~= 'string' or type(toAccountName) ~= 'string' or not transferAmount then return fail(cb) end
    if fromAccountName == toAccountName then return fail(cb) end
    local reason = cleanReason(data.reason, 'Internal transfer')

    -- Both ends must exist and belong to the player before any money moves
    if fromAccountName ~= 'checking' and not hasAccountAccess(Player, citizenid, fromAccountName) then return fail(cb, 'error.access') end
    if toAccountName ~= 'checking' and not hasAccountAccess(Player, citizenid, toAccountName) then return fail(cb, 'error.access') end

    if fromAccountName == 'checking' then
        if Player.PlayerData.money.bank < transferAmount then return fail(cb, 'error.money') end
        if not Player.RemoveMoney('bank', transferAmount, reason) then return fail(cb) end
        if not AddMoney(toAccountName, transferAmount) then
            Player.AddMoney('bank', transferAmount, 'transfer refund')
            return fail(cb)
        end
        if not CreateBankStatement(src, 'checking', transferAmount, reason, 'withdraw', 'player') then return fail(cb) end
        return cb({ success = true, message = Lang:t('success.transfer') })
    end

    if GetAccountBalance(fromAccountName) < transferAmount then return fail(cb, 'error.money') end
    if not RemoveMoney(fromAccountName, transferAmount) then return fail(cb) end
    if toAccountName == 'checking' then
        Player.AddMoney('bank', transferAmount, reason)
        if not CreateBankStatement(src, 'checking', transferAmount, reason, 'deposit', 'player') then return fail(cb) end
    elseif not AddMoney(toAccountName, transferAmount) then
        AddMoney(fromAccountName, transferAmount, 'transfer refund')
        return fail(cb)
    end
    cb({ success = true, message = Lang:t('success.transfer') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:externalTransfer', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local fromAccountName = data.fromAccountName
    local transferAmount = validAmount(data.amount)
    if type(data.toAccountNumber) ~= 'string' or type(fromAccountName) ~= 'string' or not transferAmount then return fail(cb) end
    local toPlayer = exports['uq-core']:GetPlayerByCitizenId(data.toAccountNumber)
    if not toPlayer or toPlayer.PlayerData.citizenid == citizenid then return fail(cb) end
    local reason = cleanReason(data.reason, 'External transfer')
    if fromAccountName == 'checking' then
        if Player.PlayerData.money.bank < transferAmount then return fail(cb, 'error.money') end
        if not Player.RemoveMoney('bank', transferAmount, reason) then return fail(cb) end
        toPlayer.AddMoney('bank', transferAmount, reason)
        if not CreateBankStatement(src, 'checking', transferAmount, reason, 'withdraw', 'player') then return fail(cb) end
        if not CreateBankStatement(toPlayer.PlayerData.source, 'checking', transferAmount, reason, 'deposit', 'player') then return fail(cb) end
        return cb({ success = true, message = Lang:t('success.transfer') })
    end
    if not Accounts[fromAccountName] then return fail(cb) end
    if not hasAccountAccess(Player, citizenid, fromAccountName) then return fail(cb, 'error.access') end
    if GetAccountBalance(fromAccountName) < transferAmount then return fail(cb, 'error.money') end
    if not RemoveMoney(fromAccountName, transferAmount) then return fail(cb) end
    toPlayer.AddMoney('bank', transferAmount, reason)
    if not CreateBankStatement(toPlayer.PlayerData.source, 'checking', transferAmount, reason, 'deposit', 'player') then return fail(cb) end
    cb({ success = true, message = Lang:t('success.transfer') })
end)

local lastCardOrder = {}

UQCore.Functions.CreateCallback('uq-banking:server:orderCard', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local pinNumber = tonumber(data.pin)
    if not pinNumber or pinNumber ~= math.floor(pinNumber) or pinNumber < 0 or pinNumber > 999999 then return fail(cb, 'error.pin') end

    local now = GetGameTimer()
    if lastCardOrder[src] and now - lastCardOrder[src] < (Config.cardCooldown or 30000) then return fail(cb) end

    -- Card limit: count the cards the player is already carrying
    local cards = exports['uq-inventory']:GetItemsByName(src, 'bank_card')
    if cards and #cards >= (Config.maxCards or 3) then return fail(cb) end

    local price = Config.cardPrice or 0
    if price > 0 and Player.PlayerData.money.bank < price then return fail(cb, 'error.money') end

    local info = {
        citizenid = citizenid,
        name = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname,
        cardNumber = math.random(1000000000000000, 9999999999999999),
        cardPin = pinNumber,
    }
    if price > 0 and not Player.RemoveMoney('bank', price, 'bank card fee') then return fail(cb, 'error.money') end
    if not exports['uq-inventory']:AddItem(src, 'bank_card', 1, false, info, 'uq-banking:server:orderCard') then
        if price > 0 then Player.AddMoney('bank', price, 'bank card refund') end
        return fail(cb)
    end
    lastCardOrder[src] = now
    cb({ success = true, message = Lang:t('success.card') })
end)

AddEventHandler('playerDropped', function()
    lastCardOrder[source] = nil
end)

UQCore.Functions.CreateCallback('uq-banking:server:openAccount', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid or type(data) ~= 'table' then return fail(cb) end
    local accountName = validAccountName(data.accountName)
    local initialAmount = validAmount(data.amount, true)
    if not accountName or not initialAmount then return fail(cb) end
    if Accounts[accountName] then return fail(cb) end
    if GetNumberOfAccounts(citizenid) >= Config.maxAccounts then return fail(cb, 'error.accounts') end
    if Player.PlayerData.money.bank < initialAmount then return fail(cb, 'error.money') end
    if initialAmount > 0 and not Player.RemoveMoney('bank', initialAmount, 'Opened account ' .. accountName) then return fail(cb) end
    if not CreatePlayerAccount(src, accountName, initialAmount, json.encode({})) then
        if initialAmount > 0 then Player.AddMoney('bank', initialAmount, 'account open refund') end
        return fail(cb)
    end
    if not CreateBankStatement(src, accountName, initialAmount, 'Initial deposit', 'deposit', 'shared') then return fail(cb) end
    if not CreateBankStatement(src, 'checking', initialAmount, 'Initial deposit for ' .. accountName, 'withdraw', 'player') then return fail(cb) end
    TriggerEvent('uq-log:server:CreateLog', 'banking', 'Account Opened', 'green', string.format('**%s** opened account **%s** with an initial deposit of **$%s**', GetPlayerName(src), accountName, initialAmount))
    cb({ success = true, message = Lang:t('success.account') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:renameAccount', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return cb({ success = false, message = Lang:t('error.error') }) end
    if type(data) ~= 'table' then return cb({ success = false, message = Lang:t('error.error') }) end
    local oldName = data.oldName
    local newName = validAccountName(data.newName)
    if type(oldName) ~= 'string' or not newName or not Accounts[oldName] then return cb({ success = false, message = Lang:t('error.error') }) end
    if Accounts[oldName].citizenid ~= citizenid then return cb({ success = false, message = Lang:t('error.access') }) end
    if Accounts[newName] then return cb({ success = false, message = Lang:t('error.error') }) end -- never overwrite an existing account (job accounts included)
    Accounts[newName] = Accounts[oldName]
    Accounts[newName].account_name = newName
    Accounts[oldName] = nil
    local result = MySQL.update.await('UPDATE bank_accounts SET account_name = ? WHERE account_name = ? AND citizenid = ?', { newName, oldName, citizenid })
    if not result then return cb({ success = false, message = Lang:t('error.error') }) end
    TriggerEvent('uq-log:server:CreateLog', 'banking', 'Account Renamed', 'red', string.format('**%s** renamed **%s** to **%s**', GetPlayerName(src), oldName, newName))
    cb({ success = true, message = Lang:t('success.rename') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:deleteAccount', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return cb({ success = false, message = Lang:t('error.error') }) end
    local accountName = data.accountName
    if not Accounts[accountName] then return cb({ success = false, message = Lang:t('error.error') }) end
    if Accounts[accountName].citizenid ~= citizenid then return cb({ success = false, message = Lang:t('error.access') }) end
    Accounts[accountName] = nil
    local result = MySQL.rawExecute.await('DELETE FROM bank_accounts WHERE account_name = ? AND citizenid = ?', { accountName, citizenid })
    if not result then return cb({ success = false, message = Lang:t('error.error') }) end
    TriggerEvent('uq-log:server:CreateLog', 'banking', 'Account Deleted', 'red', string.format('**%s** deleted account **%s**', GetPlayerName(src), accountName))
    cb({ success = true, message = Lang:t('success.delete') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:addUser', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return cb({ success = false, message = Lang:t('error.error') }) end
    local userToAdd = data.userName
    local accountName = data.accountName
    if type(userToAdd) ~= 'string' or #userToAdd < 1 or #userToAdd > 16 or type(accountName) ~= 'string' then return cb({ success = false, message = Lang:t('error.error') }) end
    if not Accounts[accountName] then return cb({ success = false, message = Lang:t('error.account') }) end
    if Accounts[accountName].citizenid ~= citizenid then return cb({ success = false, message = Lang:t('error.access') }) end
    local account = Accounts[accountName]
    local users = json.decode(account.users)
    for _, cid in ipairs(users) do
        if cid == userToAdd then return cb({ success = false, message = Lang:t('error.user') }) end
    end
    users[#users + 1] = userToAdd
    local usersData = json.encode(users)
    Accounts[accountName].users = usersData
    local result = MySQL.update.await('UPDATE bank_accounts SET users = ? WHERE account_name = ? AND citizenid = ?', { usersData, accountName, citizenid })
    if not result then cb({ success = false, message = Lang:t('error.error') }) end
    TriggerEvent('uq-log:server:CreateLog', 'banking', 'User Added', 'green', string.format('**%s** added **%s** to **%s**', GetPlayerName(src), userToAdd, accountName))
    cb({ success = true, message = Lang:t('success.userAdd') })
end)

UQCore.Functions.CreateCallback('uq-banking:server:removeUser', function(source, cb, data)
    local src = source
    local Player, citizenid = getPlayerAndCitizenId(src)
    if not Player or not citizenid then return cb({ success = false, message = Lang:t('error.error') }) end
    local userToRemove = data.userName
    local accountName = data.accountName
    if not Accounts[accountName] then return cb({ success = false, message = Lang:t('error.account') }) end
    if Accounts[accountName].citizenid ~= citizenid then return cb({ success = false, message = Lang:t('error.access') }) end
    local account = Accounts[accountName]
    local users = json.decode(account.users)
    local userFound = false
    for i = #users, 1, -1 do
        if users[i] == userToRemove then
            table.remove(users, i)
            userFound = true
            break
        end
    end
    if not userFound then return cb({ success = false, message = Lang:t('error.noUser') }) end
    local usersData = json.encode(users)
    Accounts[accountName].users = usersData
    local result = MySQL.update.await('UPDATE bank_accounts SET users = ? WHERE account_name = ? AND citizenid = ?', { usersData, accountName, citizenid })
    if not result then cb({ success = false, message = Lang:t('error.error') }) end
    TriggerEvent('uq-log:server:CreateLog', 'banking', 'User Removed', 'red', string.format('**%s** removed **%s** from **%s**', GetPlayerName(src), userToRemove, accountName))
    cb({ success = true, message = Lang:t('success.userRemove') })
end)

-- Items

UQCore.Functions.CreateUseableItem('bank_card', function(source, item)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return end
    if exports['uq-inventory']:GetItemByName(source, item.name) then -- inventory method, not on Player API
        TriggerClientEvent('uq-banking:client:useCard', source)
    end
end)

-- Threads

CreateThread(function()
    local accounts = MySQL.query.await('SELECT * FROM bank_accounts')

    for _, account in ipairs(accounts) do
        Accounts[account.account_name] = account
    end

    for job in pairs(UQCore.Shared.Jobs) do
        if Accounts[job] == nil then
            CreateJobAccount(job, 0)
        end
    end
end)

CreateThread(function()
    local statements = MySQL.query.await('SELECT * FROM bank_statements')
    for _, statement in ipairs(statements) do
        if statement.account_name == 'checking' then
            if not Statements[statement.citizenid] then Statements[statement.citizenid] = {} end
            if not Statements[statement.citizenid][statement.account_name] then Statements[statement.citizenid][statement.account_name] = {} end
            Statements[statement.citizenid][statement.account_name][#Statements[statement.citizenid][statement.account_name] + 1] = statement
        else
            if not Statements[statement.account_name] then Statements[statement.account_name] = {} end
            Statements[statement.account_name][#Statements[statement.account_name] + 1] = statement
        end
    end
end)

-- Commands

UQCore.Commands.Add('givecash', 'Give Cash', { { name = 'id', help = 'Player ID' }, { name = 'amount', help = 'Amount' } }, true, function(source, args)
    local src = source
    local Player = exports['uq-core']:GetPlayer(src)
    if not Player then return end
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    local target = exports['uq-core']:GetPlayer(tonumber(args[1]))
    if not target then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.noUser'), 'error') end
    local targetPed = GetPlayerPed(tonumber(args[1]))
    local targetCoords = GetEntityCoords(targetPed)
    local amount = tonumber(args[2])
    if not amount then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.amount'), 'error') end
    if amount <= 0 then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.amount'), 'error') end
    if #(playerCoords - targetCoords) > 5 then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.toofar'), 'error') end
    if Player.PlayerData.money.cash < amount then return TriggerClientEvent('UQCore:Notify', src, Lang:t('error.money'), 'error') end
    Player.RemoveMoney('cash', amount, 'cash transfer')
    target.AddMoney('cash', amount, 'cash transfer')
    TriggerClientEvent('UQCore:Notify', src, string.format(Lang:t('success.give'), amount), 'success')
    TriggerClientEvent('UQCore:Notify', target.PlayerData.source, string.format(Lang:t('success.receive'), amount), 'success')
end)
