fx_version 'cerulean'
game 'gta5'

name 'srv1_jobblips'
author 'servidor / XxKingxX'
description 'Cone invertido + texto 3D + blip de curto alcance em todos os pontos de interacao'
version '1.3.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
    'shared/pontos.lua',  -- gerado por scripts/gen-pontos.lua (nao editar a mao)
    'shared/merge.lua',
}

client_scripts {
    'client/main.lua'
}

lua54 'yes'
provide 'srv1_jobblips'
