fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'qbx_core'
description 'Qbox (qbx_core) compatibility bridge for UniqCore - lets Qbox and QBCore scripts run on uq-core'
author 'UniqCore'
repository 'https://github.com/uniqcore/uniqcore'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/groups.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

-- Files that Qbox scripts load through '@qbx_core/modules/...'
files {
    'modules/lib.lua',
    'modules/playerdata.lua',
    'modules/utils.lua',
}

dependencies {
    'uq-core',
    'ox_lib',
    'oxmysql',
}
