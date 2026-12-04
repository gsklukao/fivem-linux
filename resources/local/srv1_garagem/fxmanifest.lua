fx_version 'cerulean'
game 'gta5'

name 'srv1_garagem'
author 'servidor / XxKingxX'
description 'Atalho de laboratorio: cria veiculo do jogador no banco (player_vehicles) para testar o qbx_garages. Nao e loja de veiculos.'
version '1.0.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua'
}

server_scripts {
    'server/main.lua'
}

server_only 'yes'

dependencies {
    'qbx_core',
    'qbx_vehicles',
    'qbx_garages'
}
