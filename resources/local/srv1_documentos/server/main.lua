-- Config.CNH.Reserved e uma LISTA ({ 'C', 'D', ... }). Comparar com
-- `Reserved[category]` testava indice numerico: 'C' nunca batia e a
-- categoria reservada era concedida. Aqui a lista vira set uma vez so.
local ReservedCategory = {}
for _, cat in ipairs(Config.CNH.Reserved or {}) do
    ReservedCategory[cat] = true
end

local function GenerateCNHNumber()
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    local str = ''
    math.randomseed(os.time() + math.random(1, 100000))
    for i = 1, 7 do
        local rand = math.random(#chars)
        str = str .. string.sub(chars, rand, rand)
    end
    return Config.CNH.Prefix .. str
end

local function GetPlayer(sourceOrCitizenid)
    if type(sourceOrCitizenid) == 'number' then
        local Player = exports.qbx_core:GetPlayer(sourceOrCitizenid)
        if not Player then return nil end
        return Player, Player.PlayerData.citizenid
    elseif type(sourceOrCitizenid) == 'string' then
        local Player = exports.qbx_core:GetPlayerByCitizenId(sourceOrCitizenid)
        if not Player then return nil end
        return Player, sourceOrCitizenid
    end
    return nil
end

local function EnsureMetadata(Player)
    if not Player.PlayerData.metadata then
        Player.PlayerData.metadata = {}
    end
    if not Player.PlayerData.metadata.cnh then
        Player.PlayerData.metadata.cnh = nil
    end
    return Player.PlayerData.metadata
end

-- Fonte unica: quem manda na habilitacao e metadata.cnh (o objeto da CNH).
-- metadata.licences.driver existe no qbx_core e e usado por qbx_cityhall,
-- qbx_police (/grantlicense) e ox_inventory (license). Manter os dois em
-- sincronia aqui evita personagem com CNH e sem licenca (ou o contrario).
local function SyncDriverLicence(Player, hasCnh)
    local meta = Player.PlayerData.metadata
    meta.licences = meta.licences or {}
    if meta.licences.driver == hasCnh then return end
    meta.licences.driver = hasCnh
    Player.Functions.SetMetaData('licences', meta.licences)
end

exports('GetCNH', function(sourceOrCitizenid)
    local Player = GetPlayer(sourceOrCitizenid)
    if not Player then return nil end
    local meta = EnsureMetadata(Player)
    return meta.cnh
end)

exports('HasCategory', function(sourceOrCitizenid, category)
    local Player = GetPlayer(sourceOrCitizenid)
    if not Player then return false end
    local meta = EnsureMetadata(Player)
    if not meta.cnh or not meta.cnh.categories then return false end
    return meta.cnh.categories[category] == true
end)

exports('EnsureCNH', function(sourceOrCitizenid, categories)
    local Player, citizenid = GetPlayer(sourceOrCitizenid)
    if not Player then return false end
    local meta = EnsureMetadata(Player)
    if meta.cnh then return meta.cnh end

    local now = os.time()
    local expires = now + (Config.CNH.DefaultValidityDays * 24 * 60 * 60)

    meta.cnh = {
        number = GenerateCNHNumber(),
        categories = categories or json.decode(json.encode(Config.CNH.DefaultCategories)),
        points = 0,
        suspended = false,
        issued = now,
        expires = expires
    }

    Player.Functions.SetMetaData('cnh', meta.cnh)
    SyncDriverLicence(Player, true)
    if Config.Debug then print(('[srv1_documentos] CNH criada para %s (%s)'):format(citizenid, meta.cnh.number)) end
    return meta.cnh
end)

exports('GrantCategory', function(sourceOrCitizenid, category)
    if type(category) ~= 'string' or category == '' then return false end
    if ReservedCategory[category] then return false end
    local Player, citizenid = GetPlayer(sourceOrCitizenid)
    if not Player then return false end
    local meta = EnsureMetadata(Player)
    if not meta.cnh then
        exports.srv1_documentos:EnsureCNH(sourceOrCitizenid, {})
    end
    meta = EnsureMetadata(Player)
    if not meta.cnh.categories then meta.cnh.categories = {} end
    meta.cnh.categories[category] = true
    Player.Functions.SetMetaData('cnh', meta.cnh)
    if Config.Debug then print(('[srv1_documentos] Categoria %s concedida para %s'):format(category, citizenid)) end
    return true
end)

-- Revoga a habilitacao (decisao da policia/justica). Escreve nos dois
-- metadados para nao deixar o jogador "suspenso com licenca": cnh.suspended
-- = true (documento) e licences.driver = false (permissao).
exports('RevokeCNH', function(sourceOrCitizenid, reason)
    local Player = GetPlayer(sourceOrCitizenid)
    if not Player then return false end
    local meta = EnsureMetadata(Player)
    if not meta.cnh then return false end

    meta.cnh.suspended = true
    meta.cnh.revokedReason = reason
    meta.cnh.revokedAt = os.time()
    Player.Functions.SetMetaData('cnh', meta.cnh)
    SyncDriverLicence(Player, false)
    return true
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    if Config.Debug then print('^2[srv1_documentos]^7 Resource iniciado') end
end)

-- F4f: emite os documentos do proprio jogador (ID, passaporte e CNH).
-- Serve para personagem antigo, criado antes do starterItems ganhar o
-- passaporte. A escrita do metadata fica toda no servidor (qbx_idcard le o
-- charinfo e o ox_inventory grava), nada vem do cliente.
-- Desligado em producao (Config.AdminCommands = false). Para usar, ligue a
-- flag no shared/config.lua, reinicie o resource e desligue depois.
if Config.AdminCommands then
    lib.addCommand('documentos', {
        help = 'Emite seus documentos (ID, passaporte e CNH) - admin de plantao.',
        restricted = 'group.admin',
    }, function(source)
        if not exports.qbx_core:IsOptin(source) then
            return exports.qbx_core:Notify(source, 'Voce precisa estar de plantao como admin (/optin).', 'error')
        end
        exports.qbx_idcard:CreateMetaLicense(source, { 'id_card', 'passport', 'driver_license' })
        exports.qbx_core:Notify(source, 'Documentos emitidos: ID, passaporte e CNH.', 'success')
    end)
end
