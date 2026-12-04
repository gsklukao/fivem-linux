fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'srv1_hud'
author 'servidor-de-teste'
description 'HUD unico (glass dark): status, veiculo, voz, bussola e minimapa'
version '1.1.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
    'shared/config.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/status.lua',
    'client/vehicle.lua',
    'client/voice.lua',
    'client/compass.lua',
    'client/minimap.lua',
    'client/menu.lua',
    'client/sound.lua',
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/audio.js',
    'html/audio/*',
    'html/fonts/*',
    'shared/config.lua',
}
