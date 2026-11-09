fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_galpoes'
author 'servidor-de-teste'
description 'Galpoes compraveis espalhados no mapa, integrados ao qbx_garages'
version '0.1.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'shared/pay.lua',
    'server/main.lua',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_core',
    'qbx_garages',
    'qbx_vehicles',
}
