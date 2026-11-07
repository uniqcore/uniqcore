local KVP = 'uq_ui_theme'
local DEFAULT = { brand = '#00f8b9', radius = 0.35, condensed = true }

local theme = {}
for k, v in pairs(DEFAULT) do theme[k] = v end

local function load()
    local raw = GetResourceKvpString(KVP)
    if not raw then return end
    local ok, saved = pcall(json.decode, raw)
    if ok and type(saved) == 'table' then
        for k, v in pairs(saved) do
            if DEFAULT[k] ~= nil then theme[k] = v end
        end
    end
end

local function save()
    SetResourceKvp(KVP, json.encode(theme))
    TriggerEvent('uq-ui:themeChanged', theme)
end

local function setTheme(partial)
    if type(partial) ~= 'table' then return false end
    if type(partial.brand) == 'string' and partial.brand:match('^#%x%x%x%x%x%x$') then
        theme.brand = partial.brand:lower()
    end
    if type(partial.radius) == 'number' then
        theme.radius = math.max(0.0, math.min(1.0, partial.radius))
    end
    if type(partial.condensed) == 'boolean' then
        theme.condensed = partial.condensed
    end
    save()
    return true
end

local function resetTheme()
    for k, v in pairs(DEFAULT) do theme[k] = v end
    save()
end

exports('GetTheme', function() return theme end)
exports('SetTheme', setTheme)
exports('ResetTheme', resetTheme)

-- /uitheme #ff3b4e [radius]   |   /uitheme reset
RegisterCommand('uitheme', function(_, args)
    if args[1] == 'reset' then return resetTheme() end
    setTheme({ brand = args[1], radius = tonumber(args[2]) })
end, false)

load()
