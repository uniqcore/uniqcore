Config = {}

Config.StartWorth = 1000           -- price of 1 UQbit the first time the resource starts
Config.MinWorth = 400              -- price never drops below this
Config.MaxWorth = 2500             -- price never rises above this
Config.TickMinutes = 10            -- how often the price changes
Config.MaxChangePercent = 8        -- one tick changes the price by at most +-this percent
Config.HistorySize = 12            -- price changes shown in the phone app
Config.MaxCoinsPerTransaction = 10000
Config.ActionCooldown = 1000       -- ms between two crypto actions of the same player
