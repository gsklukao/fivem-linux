fx_version 'cerulean'
game 'gta5'

name 'srv1_documentos'
author 'servidor / XxKingxX'
description 'Documentos (RG/CNH) - RG ao nascer, CNH na prefeitura com categoria AB unificada. Nao bloqueia dirigir.'
version '1.0.0'
license 'MIT'

shared_scripts {
    'shared/config.lua',
    '@ox_lib/init.lua'
}

server_scripts {
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

lua54 'yes'
provide 'srv1_documentos'
