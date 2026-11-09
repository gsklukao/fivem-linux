fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_oficina'
author 'servidor-de-teste'
description 'Painel da oficina: dados do carro, dinamometro simulado, injecao e sugestoes'
version '0.16.3'
license 'MIT'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js',
    'web/audio.js',
    'web/assets/car.svg',
    'web/assets/audio/dyno_roll.ogg',
    'web/assets/audio/dyno_beep.ogg',
    'web/assets/audio/dyno_limit.ogg',
    'web/assets/audio/dyno_end.ogg',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
    'client/panel.lua',
    'client/shop.lua',
    'client/dyno.lua',
    'client/props.lua',
    'client/showcase.lua',
    'client/office.lua',
    'client/workshop.lua',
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
}
