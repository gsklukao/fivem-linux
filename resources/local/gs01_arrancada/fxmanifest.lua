fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_arrancada'
author 'servidor-de-teste'
description 'Arrancada + mapa do evento (pistas, props, peds, blips) num resource so'
version '0.13.2'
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
    'web/assets/clock.svg',
    'web/assets/chip.svg',
    'web/map/index.html',
    'web/map/style.css',
    'web/map/app.js',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'config/tracks.lua',
    'shared/geometry.lua',
    'config/racewars_venue.lua',
    'config/racewars_props.lua',
    'config/racewars_peds.lua',
    'config/racewars_vehicles.lua',
    'config/racewars_cars.lua',
    'config/racewars_settings.lua',
}

client_scripts {
    'client/calibration.lua',
    'client/builder.lua',
    'client/blips.lua',
    'client/markers.lua',
    'client/marker_interact.lua',
    'client/points.lua',
    'client/quickrace.lua',
    'client/commands.lua',
    'client/main.lua',
    'client/panel.lua',
    'client/npc.lua',
    'client/control.lua',
    'client/racewars_thumbs.lua',
    'client/racewars_placement.lua',
    'client/racewars_map.lua',
    'client/racewars_extras.lua',
    'client/racewars_panel.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'shared/pay.lua',
    'server/maps.lua',
    'server/points.lua',
    'server/state.lua',
    'server/npcs.lua',
    'server/db.lua',
    'server/vehicle_info.lua',
    'server/timing.lua',
    'server/quickrace.lua',
    'server/bets.lua',
    'server/bracket.lua',
    'server/double.lua',
    'server/main.lua',
    'server/racewars_state.lua',
    'server/racewars_main.lua',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'ox_target',
    'qbx_core',
}
