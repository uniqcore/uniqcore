fx_version 'cerulean'
provide 'qb-mechanicjob'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to repair/customize vehicles through a specified job'
version '3.0.0'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config/*.lua',
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client/*.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
    'carcols_gen9.meta',
    'carmodcols_gen9.meta'
}

data_file 'CARCOLS_GEN9_FILE' 'carcols_gen9.meta'
data_file 'CARMODCOLS_GEN9_FILE' 'carmodcols_gen9.meta'
