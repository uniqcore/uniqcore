fx_version "cerulean"
provide 'qb-fuel'
game "gta5"

author "Cocodrulo"
version '0.0.4'
description "A siple Fuel System for FiveM"

ui_page "html/index.html"

shared_scripts {
	'@uq-core/shared/locale.lua',
    "Config.lua",
	'locales/*.lua',
}

client_scripts {
    '@uq-ui/shared/theme.lua',
    "client/exports.lua",
    "client/main.lua"
}

server_scripts {
    "server/main.lua"
}

files {
    "html/index.html",
    "html/**/*"
}

dependency 'uq-target'

provide 'LegacyFuel'
