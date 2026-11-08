fx_version 'cerulean'
provide 'qb-radialmenu'
game 'gta5'
lua54 'yes'
author 'uniqers'
description 'Allows players quick access to a menu for various actions'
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
    'client/main.lua',
    'client/clothing.lua',
    'client/trunk.lua',
    'client/stretcher.lua'
}

server_scripts {
    'server/trunk.lua',
    'server/stretcher.lua'
}

files {
    'html/index.html',
    'html/**/*',
}
