fx_version 'cerulean'
provide 'qb-taxijob'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to work as a taxi driver and pickup npcs around the map'
version '1.5.0'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua',
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    '@PolyZone/client.lua',
    '@PolyZone/BoxZone.lua',
    '@PolyZone/EntityZone.lua',
    '@PolyZone/CircleZone.lua',
    '@PolyZone/ComboZone.lua',
    'client.lua',
}

server_script 'server.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
