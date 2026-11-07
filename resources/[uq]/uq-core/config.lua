UQCore = {}
UQCore.Config = {}

UQCore.Config.MaxPlayers = GetConvarInt('sv_maxclients', 48) -- Gets max players from config file, default 48
UQCore.Config.DefaultSpawn = vector4(-1035.71, -2731.87, 12.86, 0.0)
UQCore.Config.UpdateInterval = 5                             -- how often to update player data in minutes
UQCore.Config.StatusInterval = 5000                          -- how often to check hunger/thirst status in milliseconds

UQCore.Config.Money = {}
UQCore.Config.Money.MoneyTypes = { cash = 500, bank = 5000, crypto = 0 } -- type = startamount - Add or remove money types for your server (for ex. blackmoney = 0), remember once added it will not be removed from the database!
UQCore.Config.Money.DontAllowMinus = { 'cash', 'crypto' }                -- Money that is not allowed going in minus
UQCore.Config.Money.MinusLimit = -5000                                   -- The maximum amount you can be negative
UQCore.Config.Money.PayCheckTimeOut = 10                                 -- The time in minutes that it will give the paycheck
UQCore.Config.Money.PayCheckSociety = false                              -- If true paycheck will come from the society account that the player is employed at, requires uq-management

UQCore.Config.Player = {}
UQCore.Config.Player.HungerRate = 4.2 -- Rate at which hunger goes down.
UQCore.Config.Player.ThirstRate = 3.8 -- Rate at which thirst goes down.
UQCore.Config.Player.Bloodtypes = {
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
}

UQCore.Config.Player.PlayerDefaults = {
    citizenid = function() return UQCore.Player.CreateCitizenId() end,
    cid = 1,
    money = function()
        local moneyDefaults = {}
        for moneytype, startamount in pairs(UQCore.Config.Money.MoneyTypes) do
            moneyDefaults[moneytype] = startamount
        end
        return moneyDefaults
    end,
    optin = true,
    charinfo = {
        firstname = 'Firstname',
        lastname = 'Lastname',
        birthdate = '00-00-0000',
        gender = 0,
        nationality = 'USA',
        phone = function() return UQCore.Functions.CreatePhoneNumber() end,
        account = function() return UQCore.Functions.CreateAccountNumber() end
    },
    job = {
        name = 'unemployed',
        label = 'Civilian',
        payment = 10,
        type = 'none',
        onduty = false,
        isboss = false,
        grade = {
            name = 'Freelancer',
            level = 0
        }
    },
    gang = {
        name = 'none',
        label = 'No Gang Affiliation',
        isboss = false,
        grade = {
            name = 'none',
            level = 0
        }
    },
    metadata = {
        hunger = 100,
        thirst = 100,
        stress = 0,
        isdead = false,
        inlaststand = false,
        armor = 0,
        ishandcuffed = false,
        tracker = false,
        injail = 0,
        jailitems = {},
        status = {},
        phone = {},
        rep = {},
        currentapartment = nil,
        callsign = 'NO CALLSIGN',
        bloodtype = function() return UQCore.Config.Player.Bloodtypes[math.random(1, #UQCore.Config.Player.Bloodtypes)] end,
        fingerprint = function() return UQCore.Player.CreateFingerId() end,
        walletid = function() return UQCore.Player.CreateWalletId() end,
        criminalrecord = {
            hasRecord = false,
            date = nil
        },
        licences = {
            driver = true,
            business = false,
            weapon = false
        },
        inside = {
            house = nil,
            apartment = {
                apartmentType = nil,
                apartmentId = nil,
            }
        },
        phonedata = {
            SerialNumber = function() return UQCore.Player.CreateSerialNumber() end,
            InstalledApps = {}
        }
    },
    position = UQCore.Config.DefaultSpawn,
    items = {},
}

UQCore.Config.VehicleSpawn = {}                                -- Guard for the UQCore:Server:SpawnVehicle / CreateVehicle callbacks
UQCore.Config.VehicleSpawn.Enabled = true                      -- false disables client requested vehicle spawning completely
UQCore.Config.VehicleSpawn.MaxDistance = 100.0                 -- Max distance between player and spawn coords (SpawnVehicle only)
UQCore.Config.VehicleSpawn.Cooldown = 1500                     -- Minimum time between two spawns of the same player (ms)
UQCore.Config.VehicleSpawn.MaxPerMinute = 10                   -- Max spawns per player per minute
UQCore.Config.VehicleSpawn.BypassPermission = 'admin'          -- Ace permission that skips blacklist, cooldown, limit and distance
UQCore.Config.VehicleSpawn.Blacklist = {                       -- Models regular players can never request
    'rhino', 'lazer', 'hydra', 'savage', 'buzzard', 'buzzard2', 'valkyrie', 'valkyrie2', 'hunter', 'akula',
    'annihilator', 'annihilator2', 'apc', 'khanjali', 'oppressor', 'oppressor2', 'thruster', 'scarab', 'scarab2',
    'scarab3', 'chernobog', 'minitank', 'vigilante', 'avenger', 'avenger2', 'bombushka', 'molotok', 'nokota',
    'pyro', 'rogue', 'starling', 'tula', 'volatol', 'strikeforce', 'barrage', 'insurgent', 'insurgent2',
    'insurgent3', 'technical', 'technical2', 'technical3', 'halftrack', 'menacer', 'nightshark', 'crusader',
    'barracks', 'barracks2', 'barracks3', 'cargobob', 'cargobob2', 'cargobob3', 'cargobob4', 'besra',
    'cargoplane', 'jet', 'titan', 'blimp', 'blimp2', 'blimp3', 'dune3', 'ruiner2', 'stromberg', 'deluxo'
}

UQCore.Config.Server = {}                                    -- General server config
UQCore.Config.Server.Closed = false                          -- Set server closed (no one can join except people with ace permission 'uqadmin.join')
UQCore.Config.Server.ClosedReason = 'Server Closed'          -- Reason message to display when people can't join the server
UQCore.Config.Server.Uptime = 0                              -- Time the server has been up.
UQCore.Config.Server.Whitelist = false                       -- Enable or disable whitelist on the server
UQCore.Config.Server.WhitelistPermission = 'admin'           -- Permission that's able to enter the server when the whitelist is on
UQCore.Config.Server.PVP = true                              -- Enable or disable pvp on the server (Ability to shoot other players)
UQCore.Config.Server.Discord = ''                            -- Discord invite link
UQCore.Config.Server.CheckDuplicateLicense = true            -- Check for duplicate rockstar license on join
UQCore.Config.Server.Permissions = { 'god', 'admin', 'mod' } -- Add as many groups as you want here after creating them in your server.cfg

UQCore.Config.Commands = {}                                  -- Command Configuration
UQCore.Config.Commands.OOCColor = { 255, 151, 133 }          -- RGB color code for the OOC command

UQCore.Config.Notify = {}

UQCore.Config.Notify.NotificationStyling = {
    group = false,      -- Allow notifications to stack with a badge instead of repeating
    position = 'right', -- top-left | top-right | bottom-left | bottom-right | top | bottom | left | right | center
    progress = true     -- Display Progress Bar
}

-- These are how you define different notification variants
-- The "color" key is background of the notification
-- The "icon" key is the css-icon code, this project uses `Material Icons` & `Font Awesome`
UQCore.Config.Notify.VariantDefinitions = {
    success = {
        classes = 'success',
        icon = 'check_circle'
    },
    primary = {
        classes = 'primary',
        icon = 'notifications'
    },
    warning = {
        classes = 'warning',
        icon = 'warning'
    },
    error = {
        classes = 'error',
        icon = 'error'
    },
    police = {
        classes = 'police',
        icon = 'local_police'
    },
    ambulance = {
        classes = 'ambulance',
        icon = 'fas fa-ambulance'
    }
}
