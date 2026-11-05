fx_version 'cerulean'
provide 'qb-fitbit'
game 'gta5'

description 'UQ-FitBit'
version '1.2.0'

ui_page 'html/index.html'

shared_scripts {
    '@uq-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
}

server_script 'server/main.lua'
client_script 'client/main.lua'

files {
    'html/*'
}
