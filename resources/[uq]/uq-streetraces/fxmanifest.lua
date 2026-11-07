fx_version 'cerulean'
provide 'qb-streetraces'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to compete in quick vehicle races with wagers'
version '1.5.0'

shared_script 'config.lua'

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua',
}

server_script 'server.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}
