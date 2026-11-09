fx_version 'cerulean'
provide 'qb-vehiclekeys'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Manages vehicle doors and keys for players to lock/unlock them'
version '1.6.0'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua',
}

client_script 'client.lua'
server_script 'server.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
