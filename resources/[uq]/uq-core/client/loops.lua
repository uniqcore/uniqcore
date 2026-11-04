CreateThread(function()
    while true do
        local sleep = 1000
        if LocalPlayer.state.isLoggedIn then
            sleep = (1000 * 60) * UQCore.Config.UpdateInterval
            TriggerServerEvent('UQCore:UpdatePlayer')
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            if (UQCore.PlayerData.metadata['hunger'] <= 0 or UQCore.PlayerData.metadata['thirst'] <= 0) and not (UQCore.PlayerData.metadata['isdead'] or UQCore.PlayerData.metadata['inlaststand']) then
                local ped = PlayerPedId()
                local currentHealth = GetEntityHealth(ped)
                local decreaseThreshold = math.random(5, 10)
                SetEntityHealth(ped, currentHealth - decreaseThreshold)
            end
        end
        Wait(UQCore.Config.StatusInterval)
    end
end)
