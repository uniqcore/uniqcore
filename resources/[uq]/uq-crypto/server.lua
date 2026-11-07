local UQCore = exports['uq-core']:GetCoreObject({ 'Functions' })

local KVP_KEY = 'uq_crypto_state'
local Crypto = { Worth = Config.StartWorth, History = {} }
local lastAction = {}

-- State is kept in the server's resource key-value store, so no SQL table is needed.
local function saveState()
    SetResourceKvp(KVP_KEY, json.encode(Crypto))
end

local function loadState()
    local raw = GetResourceKvpString(KVP_KEY)
    local saved = raw and json.decode(raw)
    if type(saved) == 'table' and tonumber(saved.Worth) and type(saved.History) == 'table' then
        Crypto.Worth = math.min(Config.MaxWorth, math.max(Config.MinWorth, math.floor(saved.Worth)))
        Crypto.History = saved.History
    end
end

local function round6(n)
    return math.floor(n * 1000000 + 0.5) / 1000000
end

-- Every value from the client is untrusted: whole-number cents are not required, but it must be a finite positive amount
local function validCoins(value)
    local coins = tonumber(value)
    if not coins or coins ~= coins or coins == math.huge or coins == -math.huge then return nil end
    coins = round6(coins)
    if coins <= 0 or coins > Config.MaxCoinsPerTransaction then return nil end
    return coins
end

local function onCooldown(src)
    local now = GetGameTimer()
    if lastAction[src] and now - lastAction[src] < Config.ActionCooldown then return true end
    lastAction[src] = now
    return false
end

local function getData(Player)
    local history = {}
    for i = 1, #Crypto.History do history[i] = Crypto.History[i] end
    return {
        History = history,
        Portfolio = Player.PlayerData.money.crypto or 0,
        Worth = Crypto.Worth,
        WalletId = Player.PlayerData.metadata['walletid'],
    }
end

local function notify(src, message, title)
    TriggerClientEvent('uq-phone:client:AddTransaction', src, false, false, message, title)
end

-- Price changes

local function tick()
    local previous = Crypto.Worth
    local change = math.random(-Config.MaxChangePercent * 100, Config.MaxChangePercent * 100) / 10000
    local new = math.floor(previous * (1 + change))
    new = math.min(Config.MaxWorth, math.max(Config.MinWorth, new))
    Crypto.History[#Crypto.History + 1] = { PreviousWorth = previous, NewWorth = new }
    while #Crypto.History > Config.HistorySize do table.remove(Crypto.History, 1) end
    Crypto.Worth = new
    saveState()
end

CreateThread(function()
    math.randomseed(os.time())
    loadState()
    saveState()
    while true do
        Wait(Config.TickMinutes * 60000)
        tick()
    end
end)

AddEventHandler('playerDropped', function()
    lastAction[source] = nil
end)

-- Callbacks (used by uq-phone)

UQCore.Functions.CreateCallback('uq-crypto:server:GetCryptoData', function(source, cb)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player then return cb(false) end
    cb(getData(Player))
end)

UQCore.Functions.CreateCallback('uq-crypto:server:BuyCrypto', function(source, cb, data)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player or type(data) ~= 'table' or onCooldown(source) then return cb(false) end
    local coins = validCoins(data.Coins)
    if not coins then return cb(false) end
    local price = math.ceil(coins * Crypto.Worth) -- the client's Price is ignored
    if Player.PlayerData.money.bank < price then return cb(false) end
    if not Player.RemoveMoney('bank', price, 'crypto-buy') then return cb(false) end
    Player.AddMoney('crypto', coins, 'crypto-buy')
    notify(source, ('You bought %s UQbit(s) for $%d'):format(coins, price), 'Bought')
    cb(getData(Player))
end)

UQCore.Functions.CreateCallback('uq-crypto:server:SellCrypto', function(source, cb, data)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player or type(data) ~= 'table' or onCooldown(source) then return cb(false) end
    local coins = validCoins(data.Coins)
    if not coins then return cb(false) end
    local owned = Player.PlayerData.money.crypto or 0
    if coins > owned then
        if coins - owned > 0.000001 then return cb(false) end -- only forgive floating point dust
        coins = owned
    end
    local price = math.floor(coins * Crypto.Worth)
    if not Player.RemoveMoney('crypto', coins, 'crypto-sell') then return cb(false) end
    Player.AddMoney('bank', price, 'crypto-sell')
    notify(source, ('You sold %s UQbit(s) for $%d'):format(coins, price), 'Sold')
    cb(getData(Player))
end)

local function findOnlineByWallet(walletId)
    local players = UQCore.Functions.GetUQPlayers()
    for i = 1, #players do
        local p = players[i]
        if p and p.PlayerData.metadata['walletid'] == walletId then return p end
    end
end

UQCore.Functions.CreateCallback('uq-crypto:server:TransferCrypto', function(source, cb, data)
    local Player = exports['uq-core']:GetPlayer(source)
    if not Player or type(data) ~= 'table' or onCooldown(source) then return cb('notvalid') end
    local coins = validCoins(data.Coins)
    local walletId = data.WalletId
    if not coins or type(walletId) ~= 'string' or #walletId < 1 or #walletId > 32 then return cb('notvalid') end
    if walletId == Player.PlayerData.metadata['walletid'] then return cb('notvalid') end

    local owned = Player.PlayerData.money.crypto or 0
    if coins > owned then
        if coins - owned > 0.000001 then return cb('notenough') end
        coins = owned
    end

    local target = findOnlineByWallet(walletId)
    if target then
        if not Player.RemoveMoney('crypto', coins, 'crypto-transfer') then return cb('notenough') end
        target.AddMoney('crypto', coins, 'crypto-transfer')
        notify(source, ('You transferred %s UQbit(s) to %s'):format(coins, walletId), 'Transferred')
        notify(target.PlayerData.source, ('You received %s UQbit(s)'):format(coins), 'Received')
        return cb(getData(Player))
    end

    -- Offline owner: update the stored balance atomically in the database
    local row = MySQL.single.await('SELECT citizenid FROM players WHERE JSON_UNQUOTE(JSON_EXTRACT(metadata, "$.walletid")) = ? LIMIT 1', { walletId })
    if not row then return cb('notvalid') end
    if not Player.RemoveMoney('crypto', coins, 'crypto-transfer') then return cb('notenough') end
    local affected = MySQL.update.await('UPDATE players SET money = JSON_SET(money, "$.crypto", COALESCE(JSON_EXTRACT(money, "$.crypto"), 0) + ?) WHERE citizenid = ?', { coins, row.citizenid })
    if not affected or affected < 1 then
        Player.AddMoney('crypto', coins, 'crypto-transfer-refund')
        return cb('notvalid')
    end
    notify(source, ('You transferred %s UQbit(s) to %s'):format(coins, walletId), 'Transferred')
    cb(getData(Player))
end)

exports('GetWorth', function() return Crypto.Worth end)
