fx_version 'cerulean'
game 'gta5'

name 'srv1_instagram'
author 'servidor / XxKingxX'
description 'Instagram do servidor: feed, post com foto, curtida, comentario e perfil. App interno do celular (npwd), 100% local.'
version '1.0.0'
license 'MIT'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

dependencies {
    'qbx_core',
    'oxmysql',
    'npwd', -- a camera/galeria e a do npwd (npwd:UploadPhoto / npwd:FetchPhotos)
}

server_only 'yes'
lua54 'yes'
