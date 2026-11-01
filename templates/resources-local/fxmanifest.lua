fx_version 'cerulean'
game 'gta5'

-- Esqueleto de resource local do servidor.
-- Copie a pasta, renomeie e troque os campos abaixo antes de instalar.
name '<nome_do_resource>'
author 'servidor / XxKingxX'
description '<o que o resource faz, em uma linha>'
version '0.1.0'
license 'MIT'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

lua54 'yes'
provide '<nome_do_resource>'
