fx_version 'cerulean'
provide 'qb-scoreboard'
game 'gta5'
lua54 'yes'
author 'uniqers'
description 'Allows players to view a menu that displays various information about the server and players'
version '1.2.1'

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
