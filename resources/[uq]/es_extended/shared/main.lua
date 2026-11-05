--[[
    es_extended -> UniqCore bridge: shared helpers (client + server)

    Builds the base `ESX` table (Math, Table and string helpers). The server and client files
    add the rest of the ESX API to it. Other resources get it through
    exports['es_extended']:getSharedObject() or '@es_extended/imports.lua'.
]]

ESX = ESX or {}
ESX.Math = {}
ESX.Table = {}

function ESX.Math.Round(value, numDecimalPlaces)
    value = tonumber(value) or 0
    if numDecimalPlaces and numDecimalPlaces > 0 then
        local mult = 10 ^ numDecimalPlaces
        return math.floor(value * mult + 0.5) / mult
    end
    return math.floor(value + 0.5)
end

function ESX.Math.GroupDigits(value)
    local left, num, right = string.match(tostring(value), '^([^%d]*%d)(%d*)(.-)$')
    if not left then return tostring(value) end
    return left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

function ESX.Math.Trim(value)
    if value then
        return (string.gsub(tostring(value), '^%s*(.-)%s*$', '%1'))
    end
    return nil
end

function ESX.Math.Random(min, max) return math.random(min, max) end

ESX.Round = ESX.Math.Round
ESX.GroupDigits = ESX.Math.GroupDigits
ESX.Trim = ESX.Math.Trim

-- ───────────────────────────── tables ───────────────────────────────────────

function ESX.Table.SizeOf(t)
    local count = 0
    for _ in pairs(t or {}) do count = count + 1 end
    return count
end

function ESX.Table.Set(t)
    local set = {}
    for _, v in ipairs(t or {}) do set[v] = true end
    return set
end

function ESX.Table.IndexOf(t, value)
    for i = 1, #t do
        if t[i] == value then return i end
    end
    return -1
end

function ESX.Table.LastIndexOf(t, value)
    for i = #t, 1, -1 do
        if t[i] == value then return i end
    end
    return -1
end

function ESX.Table.Find(t, cb)
    for i = 1, #t do
        if cb(t[i]) then return t[i] end
    end
    return nil
end

function ESX.Table.FindIndex(t, cb)
    for i = 1, #t do
        if cb(t[i]) then return i end
    end
    return -1
end

function ESX.Table.Filter(t, cb)
    local out = {}
    for i = 1, #t do
        if cb(t[i]) then out[#out + 1] = t[i] end
    end
    return out
end

function ESX.Table.Map(t, cb, ...)
    local out = {}
    for i = 1, #t do out[i] = cb(t[i], ...) end
    return out
end

function ESX.Table.Reverse(t)
    local out = {}
    for i = #t, 1, -1 do out[#out + 1] = t[i] end
    return out
end

function ESX.Table.Clone(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = ESX.Table.Clone(v) end
    return out
end

function ESX.Table.Concat(t1, t2)
    local out = {}
    for i = 1, #t1 do out[#out + 1] = t1[i] end
    for i = 1, #t2 do out[#out + 1] = t2[i] end
    return out
end

function ESX.Table.Join(t, sep)
    local out = {}
    for i = 1, #t do out[i] = tostring(t[i]) end
    return table.concat(out, sep or ',')
end

function ESX.Table.Sort(t, order)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, order and function(a, b) return order(t, a, b) end or nil)
    local i = 0
    return function()
        i = i + 1
        if keys[i] ~= nil then return keys[i], t[keys[i]] end
    end
end

-- ───────────────────────────── strings / debug ──────────────────────────────

local charset = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'

function ESX.GetRandomString(length)
    length = tonumber(length) or 8
    local out = {}
    for i = 1, length do
        local n = math.random(1, #charset)
        out[i] = charset:sub(n, n)
    end
    return table.concat(out)
end

function ESX.DumpTable(tbl, indent)
    indent = indent or 0
    if type(tbl) ~= 'table' then return tostring(tbl) end
    local pad = string.rep(' ', indent)
    local lines = { '{' }
    for k, v in pairs(tbl) do
        local key = type(k) == 'number' and ('[' .. k .. ']') or tostring(k)
        if type(v) == 'table' then
            lines[#lines + 1] = ('%s  %s = %s,'):format(pad, key, ESX.DumpTable(v, indent + 2))
        else
            lines[#lines + 1] = ('%s  %s = %s,'):format(pad, key, type(v) == 'string' and ('"' .. v .. '"') or tostring(v))
        end
    end
    lines[#lines + 1] = pad .. '}'
    return table.concat(lines, '\n')
end

function ESX.GetConfig() return Config end

function ESX.Print(...) print('[es_extended]', ...) end

-- exports['es_extended']:getSharedObject() and the legacy event
exports('getSharedObject', function() return ESX end)

AddEventHandler('esx:getSharedObject', function(cb)
    if type(cb) == 'function' or type(cb) == 'table' then cb(ESX) end
end)
