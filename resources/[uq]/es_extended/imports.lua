--[[
    @es_extended/imports.lua

    Same file name and behavior as ESX's imports.lua: add it to a script with
        shared_script '@es_extended/imports.lua'
    and the global `ESX` is ready (plus ESX.PlayerData / ESX.PlayerLoaded on the client).
]]

ESX = exports['es_extended']:getSharedObject()

if not IsDuplicityVersion() then
    ESX.PlayerData = ESX.GetPlayerData()
    ESX.PlayerLoaded = ESX.IsPlayerLoaded()

    RegisterNetEvent('esx:playerLoaded', function(xPlayer)
        ESX.PlayerData = xPlayer
        ESX.PlayerLoaded = true
    end)

    RegisterNetEvent('esx:onPlayerLogout', function()
        ESX.PlayerLoaded = false
        ESX.PlayerData = {}
    end)

    RegisterNetEvent('esx:setPlayerData', function(key, val)
        ESX.PlayerData[key] = val
    end)

    RegisterNetEvent('esx:setJob', function(job)
        ESX.PlayerData.job = job
    end)

    RegisterNetEvent('esx:setAccountMoney', function(account)
        for i = 1, #(ESX.PlayerData.accounts or {}) do
            if ESX.PlayerData.accounts[i].name == account.name then
                ESX.PlayerData.accounts[i] = account
                break
            end
        end
    end)
end
