fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_arrancada_maps'
author 'servidor-de-teste'
description 'Pistas de arrancada (LSIA/Sandy): props, blips, markers e calibracao'
version '0.3.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'config/tracks.lua',
    'shared/geometry.lua',
}

client_scripts {
    'client/calibration.lua',
    'client/builder.lua',
    'client/blips.lua',
    'client/markers.lua',
    'client/commands.lua',
}

server_scripts {
    'server/state.lua',
}

dependencies {
    'ox_lib',
}
