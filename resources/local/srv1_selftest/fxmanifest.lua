fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'srv1_selftest'
description 'Checagem de saude do servidor a cada boot (gate das fases)'
version '1.0.3'
author 'servidor-de-teste'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

server_only 'yes'
