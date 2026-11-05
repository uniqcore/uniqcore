--[[
    @es_extended/locale.lua

    ESX scripts load this with shared_script '@es_extended/locale.lua' and then declare
    Locales['en'] = { ... } in their own locale files. The script's own Config.Locale picks the language.
]]

Locales = Locales or {}

function _(str, ...)
    local lang = (Config and Config.Locale) or 'en'
    local tbl = Locales[lang]
    if tbl and tbl[str] then
        return string.format(tbl[str], ...)
    end
    return ('Translation [%s][%s] does not exist'):format(lang, tostring(str))
end

function _U(str, ...)
    return (tostring(_(str, ...)):gsub('^%l', string.upper))
end

-- newer ESX name
function TranslateCap(str, ...)
    return _U(str, ...)
end

function TranslateCapNoFormat(str)
    local lang = (Config and Config.Locale) or 'en'
    local tbl = Locales[lang]
    if tbl and tbl[str] then return (tostring(tbl[str]):gsub('^%l', string.upper)) end
    return ('Translation [%s][%s] does not exist'):format(lang, tostring(str))
end
