fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'UniqCore'
description 'UQbit crypto market for uq-phone: server-side price, buy, sell and wallet transfers'
version '1.0.0'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

dependencies {
    'uq-core',
    'oxmysql'
}
