Config = {}

Config.Debug = false

Config.CNH = {
    Prefix = 'CNH-',
    DefaultValidityDays = 1825, -- 5 anos
    DefaultCategories = { AB = true }, -- carro + moto unificado
    Reserved = { 'C', 'D', 'E', 'N', 'P' } -- reservados mas desativados
}
