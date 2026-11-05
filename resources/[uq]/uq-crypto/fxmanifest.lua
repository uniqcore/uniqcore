fx_version 'cerulean'
provide 'qb-crypto'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Provides the logic for handling cryptocurrency aka qbit'
version '1.2.1'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua'
}
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}
client_script 'client.lua'

dependency 'uq-minigames'
