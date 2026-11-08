fx_version 'cerulean'
provide 'qb-multicharacter'
shared_script '@uq-core/shared/compat.lua'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to create multiple characters'
version '1.5.0'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua'
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    '@uq-apartments/config.lua',
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
}

dependencies {
    'uq-core',
    'uq-spawn'
}
