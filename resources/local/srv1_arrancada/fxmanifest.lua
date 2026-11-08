fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_arrancada'
author 'servidor-de-teste'
description 'Nucleo da arrancada: evento, bateria, tree, tempo, pontos e ranking'
version '0.9.1'
license 'MIT'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js',
    'web/assets/track-lsia.svg',
    'web/assets/track-sandy.svg',
    'web/assets/flag.svg',
    'web/assets/car.svg',
    'web/assets/trophy.svg',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
    'client/panel.lua',
    'client/npc.lua',
    'client/control.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/state.lua',
    'server/db.lua',
    'server/timing.lua',
    'server/bets.lua',
    'server/bracket.lua',
    'server/double.lua',
    'server/main.lua',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'ox_target',
    'qbx_core',
    'srv1_arrancada_maps',
}
