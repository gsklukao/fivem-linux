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
    if Config.Debug then print(('[srv1_documentos] CNH criada para %s (%s)'):format(citizenid, meta.cnh.number)) end
    return meta.cnh
end)

exports('GrantCategory', function(sourceOrCitizenid, category)
    if Config.CNH.Reserved[category] then return false end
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

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    if Config.Debug then print('^2[srv1_documentos]^7 Resource iniciado') end
end)
