-- Add to every script's fxmanifest.lua:
--   client_script '@uq-ui/shared/theme.lua'
-- The NUI calls the 'uq:getTheme' callback on load and receives a 'uq:theme' message whenever the theme changes.

local DEFAULT = { brand = '#00f8b9', radius = 0.35, condensed = true }

local function getTheme()
    local ok, theme = pcall(function() return exports['uq-ui']:GetTheme() end)
    if ok and type(theme) == 'table' then return theme end
    return DEFAULT
end

RegisterNUICallback('uq:getTheme', function(_, cb)
    cb(getTheme())
end)

AddEventHandler('uq-ui:themeChanged', function(theme)
    SendNUIMessage({ action = 'uq:theme', data = theme })
end)
