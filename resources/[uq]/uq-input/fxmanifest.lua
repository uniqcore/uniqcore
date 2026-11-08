fx_version 'cerulean'
provide 'qb-input'
game 'gta5'
lua54 'yes'
author 'uniqers'
description 'Menu that allows players to input information for various things'
version '1.2.0'

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
