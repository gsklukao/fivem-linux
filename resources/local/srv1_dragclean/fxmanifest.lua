fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_dragclean'
author 'servidor-de-teste'
description 'Drag Clean (Sandy): ymap + carros do show locais'
version '0.1.0'
license 'MIT'

this_is_a_map 'yes'

shared_script 'config/vehicles.lua'

client_scripts {
    'client/vehicles.lua',
}
