fx_version 'cerulean'
provide 'qb-radio'
game 'gta5'

description 'UQ-Radio'
version '1.2.2'

shared_script {
  '@uq-core/shared/locale.lua',
  'locales/en.lua',
  'locales/*.lua',
  'config.lua'
}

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

dependency 'pma-voice'

lua54 'yes'
