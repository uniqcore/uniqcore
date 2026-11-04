fx_version 'cerulean'
provide 'qb-apartments'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Provides players with an apartment on server join'
version '2.2.1'

shared_scripts {
    'config.lua',
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua',
    '@PolyZone/client.lua',
    '@PolyZone/BoxZone.lua',
    '@PolyZone/CircleZone.lua',
}

dependencies {
    'uq-core',
    'uq-interior',
    'uq-clothing',
    'uq-weathersync',
}
