fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'srv1_seatbelt'
author 'servidor-de-teste'
description 'Cinto de seguranca: statebag local, icone no HUD e ejecao em batida'
version '1.0.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
}

client_scripts {
    'client/main.lua',
}

dependencies {
    'ox_lib',
}
