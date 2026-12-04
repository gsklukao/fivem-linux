fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_racewars'
author 'servidor-de-teste'
description 'RaceWars LSIA: props/peds/veiculos do Map Editor + painel admin'
version '0.2.0'
license 'MIT'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config/venue.lua',
    'config/props.lua',
    'config/peds.lua',
    'config/vehicles.lua',
    'config/cars.lua',
    'config/settings.lua',
}

client_scripts {
    'client/thumbs.lua',
    'client/placement.lua',
    'client/map.lua',
    'client/extras.lua',
    'client/panel.lua',
}

server_scripts {
    'server/state.lua',
    'server/main.lua',
}

dependencies {
    'ox_lib',
}
