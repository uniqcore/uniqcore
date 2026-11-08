fx_version 'cerulean'
provide 'qb-doorlock'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Door management system allowing players to lock and unlock doors'
version '2.0.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    'configs/*.lua',
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
}

server_script 'server.lua'
client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua'
}

files {
    'html/index.html',
    'html/**/*',
}
