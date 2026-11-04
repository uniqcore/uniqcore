RegisterNetEvent('uq-radialmenu:server:RemoveStretcher', function(pos, stretcherObject)
    TriggerClientEvent('uq-radialmenu:client:RemoveStretcherFromArea', -1, pos, stretcherObject)
end)

RegisterNetEvent('uq-radialmenu:Stretcher:BusyCheck', function(target, type)
    local src = source
    if not IsCloseToTarget(src, target) then return end
    TriggerClientEvent('uq-radialmenu:Stretcher:client:BusyCheck', target, source, type)
end)

RegisterNetEvent('uq-radialmenu:server:BusyResult', function(isBusy, target, type)
    local src = source
    if not IsCloseToTarget(src, target) then return end
    TriggerClientEvent('uq-radialmenu:client:Result', target, isBusy, type)
end)
