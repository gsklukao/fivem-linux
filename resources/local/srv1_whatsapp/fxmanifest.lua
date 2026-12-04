fx_version 'cerulean'
game 'gta5'

name 'srv1_whatsapp'
author 'servidor / XxKingxX'
description 'WhatsApp do servidor: conversas 1:1, texto, foto, confirmacao de leitura e chamada de voz (pma-voice). App interno do celular (npwd), 100% local.'
version '1.0.0'
license 'MIT'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

dependencies {
    'qbx_core',
    'oxmysql',
    'pma-voice',
    'npwd', -- a camera/galeria e a do npwd (npwd:UploadPhoto / npwd:FetchPhotos)
}

server_only 'yes'
lua54 'yes'
