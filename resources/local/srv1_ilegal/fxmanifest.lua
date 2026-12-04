fx_version 'cerulean'
game 'gta5'

name 'srv1_ilegal'
author 'servidor-de-teste'
description 'Mercado Negro escondido: /ilegal revela o ponto e abre a loja (servidor valida)'
version '1.0.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client.lua',
}

server_scripts {
    'server.lua',
}

lua54 'yes'
