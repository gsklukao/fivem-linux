-- server/main.lua — galpoes: seed, compra, chaveiros, venda e registro no
-- qbx_garages. Toda acao e validada aqui; o cliente so escolhe a opcao.

local RES = GetCurrentResourceName()
local GALPOES = {}

local function garageName(id)
    return 'galpao_' .. id
end

-- ---------------------------------------------------------------- dados

local function ensureTables()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS srv1_galpoes (
            id VARCHAR(32) NOT NULL,
            label VARCHAR(80) NOT NULL,
            owner VARCHAR(64) DEFAULT NULL,
            keyholders LONGTEXT NOT NULL,
            price INT NOT NULL DEFAULT 0,
            door_x DECIMAL(10,3) NOT NULL,
            door_y DECIMAL(10,3) NOT NULL,
            door_z DECIMAL(10,3) NOT NULL,
            door_h DECIMAL(6,2) NOT NULL DEFAULT 0,
            garage_x DECIMAL(10,3) NOT NULL,
            garage_y DECIMAL(10,3) NOT NULL,
            garage_z DECIMAL(10,3) NOT NULL,
            garage_h DECIMAL(6,2) NOT NULL DEFAULT 0,
            slots INT NOT NULL DEFAULT 8,
            sold_at DATETIME DEFAULT NULL,
            PRIMARY KEY (id),
            KEY owner (owner)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
end

local function seed()
    for _, spot in ipairs(Galpoes.spots) do
        MySQL.insert.await([[
            INSERT INTO srv1_galpoes
                (id, label, keyholders, price, door_x, door_y, door_z, door_h,
                 garage_x, garage_y, garage_z, garage_h, slots)
            VALUES (?, ?, '[]', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                label = VALUES(label),
                price = VALUES(price),
                door_x = VALUES(door_x), door_y = VALUES(door_y),
                door_z = VALUES(door_z), door_h = VALUES(door_h),
                garage_x = VALUES(garage_x), garage_y = VALUES(garage_y),
                garage_z = VALUES(garage_z), garage_h = VALUES(garage_h),
                slots = VALUES(slots)
        ]], {
            spot.id, spot.label, spot.price,
            spot.door.x, spot.door.y, spot.door.z, spot.door.h,
            spot.garage.x, spot.garage.y, spot.garage.z, spot.garage.h,
            spot.slots,
        })
    end
end

local function decodeList(raw)
    if type(raw) == 'table' then return raw end
    if not raw or raw == '' then return {} end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' then return data end
    return {}
end

local function loadAll()
    GALPOES = {}
    local rows = MySQL.query.await('SELECT * FROM srv1_galpoes') or {}

    for _, row in ipairs(rows) do
        GALPOES[row.id] = {
            id = row.id,
            label = row.label,
            owner = row.owner,
            keyholders = decodeList(row.keyholders),
            price = tonumber(row.price) or 0,
            slots = tonumber(row.slots) or 8,
            door = {
                x = tonumber(row.door_x), y = tonumber(row.door_y),
                z = tonumber(row.door_z), h = tonumber(row.door_h) or 0.0,
            },
            garage = {
                x = tonumber(row.garage_x), y = tonumber(row.garage_y),
                z = tonumber(row.garage_z), h = tonumber(row.garage_h) or 0.0,
            },
        }
    end
end

-- Se o proprietario estiver online, manda recarregar blips/targets.
local function refreshClient(src)
    if src then
        TriggerClientEvent('srv1_galpoes:refresh', src)
    else
        TriggerClientEvent('srv1_galpoes:refresh', -1)
    end
end

-- ---------------------------------------------------------------- garagem

local function canAccess(id, citizenid)
    local g = GALPOES[id]
    if not g or not citizenid then return false end
    if g.owner == citizenid then return true end
    for _, k in ipairs(g.keyholders) do
        if k == citizenid then return true end
    end
    return false
end

local function registerGarage(id)
    local g = GALPOES[id]
    if not g or not g.owner then return end

    exports.qbx_garages:RegisterGarage(garageName(id), {
        label = g.label,
        vehicleType = 'car',
        accessPoints = {
            {
                coords = vec4(g.garage.x, g.garage.y, g.garage.z, g.garage.h),
                spawn = vec4(g.garage.x, g.garage.y, g.garage.z, g.garage.h),
                blip = false,
            },
        },
        canAccess = function(source)
            local player = exports.qbx_core:GetPlayer(source)
            if not player then return false end
            return canAccess(id, player.PlayerData.citizenid)
        end,
    })
end

local function registerAll()
    for id, g in pairs(GALPOES) do
        if g.owner then registerGarage(id) end
    end
end

local function saveKeyholders(id)
    local g = GALPOES[id]
    if not g then return end
    MySQL.update.await('UPDATE srv1_galpoes SET keyholders = ? WHERE id = ?',
        { json.encode(g.keyholders), id })
    registerGarage(id)
end

-- ---------------------------------------------------------------- helpers

local function playerOf(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return nil end
    return player, player.PlayerData
end

local function nearDoor(src, g)
    local coords = GetEntityCoords(GetPlayerPed(src))
    local dx = coords.x - g.door.x
    local dy = coords.y - g.door.y
    local dz = coords.z - g.door.z
    return (dx * dx + dy * dy + dz * dz) <= 8.0 * 8.0
end

local function ownedCount(citizenid)
    local n = 0
    for _, g in pairs(GALPOES) do
        if g.owner == citizenid then n = n + 1 end
    end
    return n
end

local function pub(id, citizenid)
    local g = GALPOES[id]
    if not g then return nil end

    local mine = citizenid ~= nil and g.owner == citizenid
    local key = false
    if citizenid and not mine then
        for _, k in ipairs(g.keyholders) do
            if k == citizenid then key = true break end
        end
    end

    return {
        id = g.id,
        label = g.label,
        price = g.price,
        slots = g.slots,
        owner = g.owner ~= nil,
        sold = g.owner ~= nil,
        mine = mine,
        keyholder = key,
        door = g.door,
        garage = g.garage,
    }
end

-- ---------------------------------------------------------------- callbacks

lib.callback.register('srv1_galpoes:list', function(src)
    local player = playerOf(src)
    local citizenid = player and player.PlayerData.citizenid or nil

    local out = {}
    for _, spot in ipairs(Galpoes.spots) do
        local item = pub(spot.id, citizenid)
        if item then out[#out + 1] = item end
    end

    return { ok = true, spots = out, sellRate = Galpoes.sellRate }
end)

lib.callback.register('srv1_galpoes:buy', function(src, id)
    local player, data = playerOf(src)
    if not player then return { ok = false, msg = 'jogador invalido' } end

    local g = GALPOES[id]
    if not g then return { ok = false, msg = 'galpao desconhecido' } end
    if g.owner then return { ok = false, msg = 'esse galpao ja tem dono' } end
    if not nearDoor(src, g) then return { ok = false, msg = 'chegue mais perto da porta' } end

    local limit = Galpoes.maxPerPlayer or 3
    if ownedCount(data.citizenid) >= limit then
        return { ok = false, msg = ('limite de %d galpoes por jogador'):format(limit) }
    end

    local paid, cashPaid, bankPaid, missing = Pay.charge(player, g.price, 'galpao-compra')
    if not paid then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    local updated = MySQL.update.await([[
        UPDATE srv1_galpoes SET owner = ?, sold_at = NOW()
        WHERE id = ? AND owner IS NULL
    ]], { data.citizenid, id })

    if tonumber(updated) ~= 1 then
        Pay.refund(player, cashPaid, bankPaid, 'galpao-estorno')
        return { ok = false, msg = 'outro jogador comprou antes; valor estornado' }
    end

    g.owner = data.citizenid
    g.keyholders = {}
    registerGarage(id)
    refreshClient()

    return {
        ok = true,
        msg = ('%s comprado por R$ %d (%s)'):format(g.label, g.price, Pay.describe(cashPaid, bankPaid)),
        spot = pub(id, data.citizenid),
    }
end)

lib.callback.register('srv1_galpoes:manage', function(src, id, action, payload)
    local player, data = playerOf(src)
    if not player then return { ok = false, msg = 'jogador invalido' } end

    local g = GALPOES[id]
    if not g then return { ok = false, msg = 'galpao desconhecido' } end
    if g.owner ~= data.citizenid then return { ok = false, msg = 'so o dono gerencia' } end

    payload = type(payload) == 'table' and payload or {}

    if action == 'rename' then
        local label = tostring(payload.label or ''):gsub('^%s+', ''):gsub('%s+$', ''):sub(1, 80)
        if #label < 3 then return { ok = false, msg = 'nome muito curto' } end
        MySQL.update.await('UPDATE srv1_galpoes SET label = ? WHERE id = ?', { label, id })
        g.label = label
        registerGarage(id)
        refreshClient()
        return { ok = true, msg = 'galpao renomeado' }
    end

    if action == 'keyholder_add' then
        if #g.keyholders >= 6 then return { ok = false, msg = 'limite de 6 chaveiros' } end

        local targetId = tonumber(payload.source)
        local citizenid

        if targetId then
            local other = exports.qbx_core:GetPlayer(targetId)
            if not other then return { ok = false, msg = 'jogador nao encontrado' } end
            citizenid = other.PlayerData.citizenid
        else
            local cid = tostring(payload.citizenid or ''):upper():gsub('%s+', '')
            if #cid < 3 then return { ok = false, msg = 'citizenid invalido' } end
            local row = MySQL.single.await('SELECT citizenid FROM players WHERE citizenid = ?', { cid })
            if not row then return { ok = false, msg = 'citizenid nao existe' } end
            citizenid = row.citizenid
        end

        if citizenid == g.owner then return { ok = false, msg = 'o dono ja tem acesso' } end
        for _, k in ipairs(g.keyholders) do
            if k == citizenid then return { ok = false, msg = 'ja e chaveiro' } end
        end

        g.keyholders[#g.keyholders + 1] = citizenid
        saveKeyholders(id)
        refreshClient()
        return { ok = true, msg = ('chaveiro %s adicionado'):format(citizenid) }
    end

    if action == 'keyholder_remove' then
        local citizenid = tostring(payload.citizenid or '')
        local out = {}
        local removed = false

        for _, k in ipairs(g.keyholders) do
            if k == citizenid then removed = true else out[#out + 1] = k end
        end
        if not removed then return { ok = false, msg = 'nao e chaveiro' } end

        g.keyholders = out
        saveKeyholders(id)
        refreshClient()
        return { ok = true, msg = 'chaveiro removido' }
    end

    if action == 'sell' then
        if not nearDoor(src, g) then return { ok = false, msg = 'chegue mais perto da porta' } end

        local refund = math.floor(g.price * (Galpoes.sellRate or 0.60))
        MySQL.update.await([[
            UPDATE srv1_galpoes SET owner = NULL, keyholders = '[]', sold_at = NULL
            WHERE id = ?
        ]], { id })

        -- veiculos guardados no galpao voltam para a garagem publica
        MySQL.update.await([[
            UPDATE player_vehicles SET garage = 'pillboxgarage'
            WHERE garage = ? AND state = 1
        ]], { garageName(id) })

        g.owner = nil
        g.keyholders = {}
        registerGarage(id)
        refreshClient()

        Pay.refund(player, 0, refund, 'galpao-venda')
        return { ok = true, msg = ('galpao vendido por R$ %d (60%%)'):format(refund) }
    end

    if action == 'transfer' then
        if not nearDoor(src, g) then return { ok = false, msg = 'chegue mais perto da porta' } end

        local targetId = tonumber(payload.source)
        local other = targetId and exports.qbx_core:GetPlayer(targetId)
        if not other then return { ok = false, msg = 'jogador nao encontrado' } end
        if other.PlayerData.citizenid == data.citizenid then return { ok = false, msg = 'voce ja e o dono' } end

        MySQL.update.await('UPDATE srv1_galpoes SET owner = ?, keyholders = ? WHERE id = ?',
            { other.PlayerData.citizenid, json.encode({}), id })

        g.owner = other.PlayerData.citizenid
        g.keyholders = {}
        registerGarage(id)
        refreshClient()

        TriggerClientEvent('ox_lib:notify', targetId, {
            title = 'Galpao',
            description = ('voce recebeu o galpao %s'):format(g.label),
            type = 'success',
        })

        return { ok = true, msg = 'galpao transferido' }
    end

    return { ok = false, msg = 'acao desconhecida' }
end)

-- ---------------------------------------------------------------- boot

CreateThread(function()
    ensureTables()
    seed()
    loadAll()
    registerAll()

    local owned = 0
    for _, g in pairs(GALPOES) do
        if g.owner then owned = owned + 1 end
    end

    print(('[srv1_galpoes] %d galpoes, %d com dono, garagens registradas')
        :format(#Galpoes.spots, owned))
end)
