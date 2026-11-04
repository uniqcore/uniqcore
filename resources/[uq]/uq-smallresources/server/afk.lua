RegisterNetEvent('KickForAFK', function()
    DropPlayer(source, Lang:t('afk.kick_message'))
end)

UQCore.Functions.CreateCallback('uq-afkkick:server:GetPermissions', function(source, cb)
    cb(UQCore.Functions.GetPermission(source))
end)
