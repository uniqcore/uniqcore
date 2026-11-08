fx_version 'cerulean'
provide 'qb-menu'
game 'gta5'
lua54 'yes'
author 'uniqers'
description 'Menu of options for players to interact with to do certain tasks'
version '1.5.0'

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
