fx_version 'cerulean'
provide 'qb-storerobbery'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to rob various stores on the map for money and items'
version '1.5.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua'
}
server_script 'server.lua'

files {
    'html/index.html',
    'html/**/*'
}
