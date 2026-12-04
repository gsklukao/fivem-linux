fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'srv1_deathscreen'
author 'servidor-de-teste'
description 'Tela de morte (NUI): segura o jogador, bloqueia telefone/voz/inventario e deixa so o E'
version '1.1.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
}

client_scripts {
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/fonts/*',
}
