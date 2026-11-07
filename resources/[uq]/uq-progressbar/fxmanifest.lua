fx_version 'cerulean'
game 'gta5'
lua54 'yes'

provide 'progressbar'

author 'uniqers'
description 'uq-progressbar - UniqCore progress bar (qb-progressbar compatible API)'
version '1.0.0'

ui_page 'html/index.html'

shared_script 'config.lua'

client_scripts {
    '@uq-ui/shared/theme.lua',
    'client/main.lua',
}

files {
    'html/index.html',
    'html/**/*',
}
