fx_version 'cerulean'
provide 'qb-banking'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to deposit/withdraw money from their bank/job account and create shared accounts'
version '2.0.0'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua'
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    '@PolyZone/client.lua',
    '@PolyZone/BoxZone.lua',
    '@PolyZone/EntityZone.lua',
    '@PolyZone/CircleZone.lua',
    '@PolyZone/ComboZone.lua',
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
