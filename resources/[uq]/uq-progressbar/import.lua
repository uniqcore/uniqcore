-- Optional helper: client_script '@uq-progressbar/import.lua'
-- Usage:  if UQProgress({ label = 'Repairing', duration = 5000, canCancel = true }) then ... end
function UQProgress(data)
    local p = promise.new()
    exports['uq-progressbar']:Progress(data, function(cancelled)
        p:resolve(not cancelled)
    end)
    return Citizen.Await(p) -- true = finished, false = cancelled
end
