--[[
    es_extended -> UniqCore bridge: configuration (shared)
]]

Config = {}

Config.Locale = 'en'

-- ESX accounts: name -> label (shown to ESX scripts through xPlayer.accounts / getAccount)
Config.Accounts = {
    money = 'Cash',
    bank = 'Bank',
    black_money = 'Dirty Money',
}

-- Order in which accounts are listed in xPlayer.accounts
Config.AccountOrder = { 'money', 'bank', 'black_money' }

-- ESX account -> uq-core money type.
-- black_money does not exist in uq-core by default. The bridge adds it to every character on login
-- (money.black_money, saved with the character), so no uq-core config change is needed.
Config.AccountMap = {
    money = 'cash',
    bank = 'bank',
    black_money = 'black_money',
}

-- ESX item weights are small integers (kg), uq-inventory weights are grams.
-- ESX weight = uq weight / WeightScale
Config.WeightScale = 1000

-- Inventory limit as ESX scripts see it (xPlayer.getMaxWeight). Keep it equal to
-- Config.MaxWeight of uq-inventory divided by WeightScale (120000 / 1000).
Config.MaxWeight = 120

-- ESX group -> uq-core permission (ace group). 'user' has no permission.
Config.GroupMap = {
    superadmin = 'god',
    admin = 'admin',
    mod = 'mod',
}
-- Highest first
Config.GroupOrder = { 'superadmin', 'admin', 'mod' }

-- xPlayer.identifier: 'citizenid' is the only supported mode. ESX scripts that store the identifier in
-- their own tables keep working when the old identifiers were converted (tools/uq-migrate.py esx-db).
Config.Identifier = 'citizenid'

-- ESX.GetIdentifier(source): strip the 'license:' prefix like ESX Legacy 1.9+
Config.StripIdentifierPrefix = true
