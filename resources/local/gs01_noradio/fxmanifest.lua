fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'srv1_noradio'
author 'servidor-de-teste'
description 'Desliga o radio de musica do veiculo (nao afeta o radio de voz do pma-voice)'
version '1.0.0'
license 'MIT'

client_scripts {
    'client/main.lua',
}

dependencies {
    'pma-voice',
}
