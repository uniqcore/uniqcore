fx_version 'cerulean'
provide 'qb-target'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'
author 'BerkieB, uniqers'
description 'Allows players to interact with various objects and entities in the world'
version '5.5.0'

ui_page 'html/index.html'

client_scripts {
	'@uq-ui/shared/theme.lua',
	'@PolyZone/client.lua',
	'@PolyZone/BoxZone.lua',
	'@PolyZone/EntityZone.lua',
	'@PolyZone/CircleZone.lua',
	'@PolyZone/ComboZone.lua',
	'config.lua',
	'client.lua',
	'registration.lua',
	'peds.lua',
}

files {
	'data/*.lua',
	'html/index.html',
	'html/**/*',
}

dependency 'PolyZone'
