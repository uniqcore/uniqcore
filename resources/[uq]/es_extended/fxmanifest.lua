fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'es_extended'
description 'ESX (es_extended) compatibility bridge for UniqCore - lets ESX scripts run on uq-core'
author 'UniqCore'
repository 'https://github.com/uniqcore/uniqcore'
version '1.0.0'

shared_scripts {
    'config.lua',
    'shared/main.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

-- Files that ESX scripts load through '@es_extended/...'
files {
    'imports.lua',
    'locale.lua',
}

dependencies {
    'uq-core',
}
