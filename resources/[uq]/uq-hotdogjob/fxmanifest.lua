fx_version 'cerulean'
provide 'qb-hotdogjob'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to sell hotdogs to npcs for money'
version '1.5.0'

ui_page 'html/index.html'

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
    'client.lua'
}

server_script 'server.lua'

files {
    'html/index.html',
    'html/**/*',
}
