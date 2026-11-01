Config = {}

Config.Debug = false

Config.CNH = {
    Prefix = 'CNH-',
    DefaultValidityDays = 1825, -- 5 anos
    DefaultCategories = { AB = true }, -- carro + moto unificado
    -- Reservados nesta fase (caminhao/onibus/carreta). Sao categorias que o
    -- jogador NAO pode receber por export hoje; viram liberaveis no futuro.
    Reserved = { 'C', 'D', 'E', 'N', 'P' }
}

-- Comandos de laboratorio (/documentos). Ficam desligados em producao: um
-- admin de plantao pode ligar temporariamente para emitir documento de
-- personagem antigo (criado antes do starterItems) e desligar depois.
Config.AdminCommands = false
