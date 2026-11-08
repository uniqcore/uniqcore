fx_version 'cerulean'
provide 'qb-vehiclesales'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to set their vehicles on display for sale to other players'
version '1.5.0'

shared_scripts {
    'config.lua',
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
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
