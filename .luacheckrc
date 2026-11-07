-- Luacheck config for FiveM resources. Run through tools/lint.py (it rewrites FiveM-only syntax first).
std = 'lua54'
max_line_length = false
codes = true

-- FiveM exposes thousands of natives as globals, so undefined-global checks (11x) are left off.
-- Everything that can catch a real bug without needing the native list stays on.
only = {
    '011', -- syntax errors
    '021', -- invalid inline option
    '023', -- unpaired inline option
    '211', -- unused local variable
    '212', -- unused argument (see ignore below)
    '213', -- unused loop variable
    '311', -- value assigned to a variable is unused
    '321', -- accessing uninitialized variable
    '411', -- redefinition of local
    '421', -- shadowing a local
    '511', -- unreachable code
    '512', -- loop executed at most once
    '521', -- unused label
    '531', -- left-hand side of assignment too short
    '532', -- left-hand side of assignment too long
    '541', -- empty do end
    '551', -- empty statement
}

ignore = {
    '212/_.*', -- unused arguments starting with _
    '212/self',
    '212/source',
    '212/cb',
}

exclude_files = {
    '**/node_modules/**',
}
