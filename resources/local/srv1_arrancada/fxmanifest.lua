fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_arrancada'
author 'servidor-de-teste'
description 'Nucleo da arrancada: evento, bateria, tree, tempo, pontos e ranking'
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
    'server/db.lua',
    'server/timing.lua',
    'server/bracket.lua',
    'server/main.lua',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_core',
    'srv1_arrancada_maps',
}
