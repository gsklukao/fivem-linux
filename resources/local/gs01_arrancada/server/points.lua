-- server/points.lua — pontos por pista (largada, chegada, boxes, checkpoints).
--
-- Fonte da verdade: data/points.json. O staff cadastra pelo painel com a
-- posição do personagem ("usar minha posição"), o servidor valida e grava.
-- Quando existem largada + chegada, a geometria da pista (origem, rumo e
-- distância) passa a ser derivada delas — o editor visual manda na corrida.

local FILE = 'data/points.json'

local KINDS = {
    start = true, finish = true, garage = true, admin = true, interact = true,
}

local MAX_CHECKPOINTS = 20
local MAX_POINTS = 60

local data = {}      -- [track] = { start=..., finish=..., garage=..., admin=..., interact=..., checkpoints={} }
local total = 0

local function validCoords(x, y, z)
    return type(x) == 'number' and type(y) == 'number' and type(z) == 'number'
        and math.abs(x) <= 12000.0 and math.abs(y) <= 12000.0
        and z >= -200.0 and z <= 4000.0
end

local function normalizePos(pos)
    if type(pos) ~= 'table' then return nil end

    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
    local heading = tonumber(pos.heading) or 0.0
    if not validCoords(x, y, z) then return nil end

    return {
        x = x, y = y, z = z,
        heading = heading % 360.0,
    }
end

local function listOf(track)
    local t = data[track]
    if not t then
        t = { checkpoints = {} }
        data[track] = t
    end
    if type(t.checkpoints) ~= 'table' then t.checkpoints = {} end
    return t
end

local function countAll()
    local n = 0
    for _, t in pairs(data) do
        for kind in pairs(KINDS) do
            if t[kind] then n = n + 1 end
        end
        n = n + #(t.checkpoints or {})
    end
    total = n
    return n
end

local function persist()
    local ok, encoded = pcall(json.encode, data, { indent = true })
    if not ok then return false end
    return SaveResourceFile(GetCurrentResourceName(), FILE, encoded, -1) == true
end

local function broadcast()
    -- Pontos sao ferramenta de staff: so quem tem ACE recebe.
    local payload = Points.all()
    for _, src in ipairs(GetPlayers()) do
        local player = tonumber(src)
        if player and (IsPlayerAceAllowed(player, 'srv1.pista') or IsPlayerAceAllowed(player, 'srv1.arrancada')) then
            TriggerClientEvent('srv1_arrancada:points', player, payload)
        end
    end
end

---Deriva origem/rumo/distancia da pista a partir dos pontos largada+chegada.
local function applyGeometry(id)
    local t = Tracks[id]
    local p = data[id]
    if not t or not p or not p.start or not p.finish then return false end

    local dx = p.finish.x - p.start.x
    local dy = p.finish.y - p.start.y
    local dist = math.sqrt(dx * dx + dy * dy)

    if dist < 10.0 then return false, 'largada e chegada muito perto' end

    local bearing = math.deg(math.atan2(dx, dy)) % 360.0

    t.origin = vec3(p.start.x, p.start.y, p.start.z)
    t.bearing = bearing
    t.distance = dist
    t.calibrated = true

    for _, m in ipairs(t.markers or {}) do
        if m.id == 'largada' then
            m.d = 0.0
        elseif m.id == 'chegada' then
            m.d = dist
        end
    end

    -- Checkpoints guardados como coordenada viram (d, l) no eixo da pista.
    local r = math.rad(bearing)
    local fx, fy = math.sin(r), math.cos(r)
    local rx, ry = math.cos(r), -math.sin(r)

    t.checkpoints = {}
    for _, cp in ipairs(p.checkpoints or {}) do
        local cdx, cdy = cp.x - p.start.x, cp.y - p.start.y
        t.checkpoints[#t.checkpoints + 1] = {
            d = cdx * fx + cdy * fy,
            l = cdx * rx + cdy * ry,
            radius = tonumber(cp.radius) or 30.0,
        }
    end

    TriggerClientEvent('srv1_arrancada:calibrationChanged', -1, id,
        { x = p.start.x, y = p.start.y, z = p.start.z }, bearing)

    print(('[srv1_arrancada] pista "%s" derivada dos pontos: %.1f m | rumo %.1f | %d checkpoint(s)')
        :format(id, dist, bearing, #t.checkpoints))

    return true
end

local function load()
    local raw = LoadResourceFile(GetCurrentResourceName(), FILE)
    if not raw or raw == '' then return end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= 'table' then
        print('[srv1_arrancada] points.json invalido (ignorado)')
        return
    end

    for id, v in pairs(decoded) do
        if Tracks[id] and type(v) == 'table' then
            local entry = { checkpoints = {} }

            for kind in pairs(KINDS) do
                local pos = normalizePos(v[kind])
                if pos then entry[kind] = pos end
            end

            for i, cp in ipairs(type(v.checkpoints) == 'table' and v.checkpoints or {}) do
                if i > MAX_CHECKPOINTS then break end
                local pos = normalizePos(cp)
                if pos then entry.checkpoints[#entry.checkpoints + 1] = pos end
            end

            data[id] = entry
        end
    end

    countAll()

    for id in pairs(data) do
        applyGeometry(id)
    end
end

Points = {}

function Points.all()
    local out = {}
    for id, t in pairs(data) do
        local row = { checkpoints = {} }
        for kind in pairs(KINDS) do
            if t[kind] then
                local p = t[kind]
                row[kind] = { x = p.x, y = p.y, z = p.z, heading = p.heading or 0.0 }
            end
        end
        for _, cp in ipairs(t.checkpoints or {}) do
            row.checkpoints[#row.checkpoints + 1] = {
                x = cp.x, y = cp.y, z = cp.z, heading = cp.heading or 0.0,
            }
        end
        out[id] = row
    end
    return out
end

function Points.count()
    return total
end

---Salva um ponto. index so vale para checkpoint (1..MAX_CHECKPOINTS).
---@return boolean ok, string? msg
function Points.save(src, track, kind, pos, index)
    if not IsPlayerAceAllowed(src, 'srv1.pista') and not IsPlayerAceAllowed(src, 'srv1.arrancada') then
        return false, 'sem permissao'
    end

    track = tostring(track or '')
    kind = tostring(kind or '')

    if not Tracks[track] then return false, 'pista desconhecida' end
    if kind ~= 'checkpoint' and not KINDS[kind] then return false, 'tipo de ponto invalido' end

    local p = normalizePos(pos)
    if not p then return false, 'coordenadas fora do mapa' end

    local entry = listOf(track)

    if kind == 'checkpoint' then
        index = tonumber(index) or (#entry.checkpoints + 1)
        index = math.floor(index)
        if index < 1 or index > MAX_CHECKPOINTS then return false, 'indice invalido' end

        if #entry.checkpoints >= MAX_CHECKPOINTS and not entry.checkpoints[index] then
            return false, ('limite de %d checkpoints'):format(MAX_CHECKPOINTS)
        end

        entry.checkpoints[index] = p
    else
        entry[kind] = p
    end

    countAll()
    if total > MAX_POINTS then
        if kind == 'checkpoint' then
            entry.checkpoints[index] = nil
        else
            entry[kind] = nil
        end
        countAll()
        return false, ('limite de %d pontos por recurso'):format(MAX_POINTS)
    end

    if not persist() then
        return false, 'falha ao gravar points.json'
    end

    if kind == 'start' or kind == 'finish' then
        applyGeometry(track)
    end

    broadcast()

    print(('[srv1_arrancada] ponto %s salvo em %s | %.2f, %.2f, %.2f | heading %.1f')
        :format(kind == 'checkpoint' and ('checkpoint #' .. tostring(index)) or kind,
            track, p.x, p.y, p.z, p.heading))

    return true, ('%s salvo em %s'):format(kind, Tracks[track].shortLabel or track)
end

function Points.remove(src, track, kind, index)
    if not IsPlayerAceAllowed(src, 'srv1.pista') and not IsPlayerAceAllowed(src, 'srv1.arrancada') then
        return false, 'sem permissao'
    end

    track = tostring(track or '')
    kind = tostring(kind or '')

    local entry = data[track]
    if not Tracks[track] or not entry then return false, 'nada para remover' end

    local removed = false

    if kind == 'checkpoint' then
        index = math.floor(tonumber(index) or 0)
        if index >= 1 and entry.checkpoints[index] then
            table.remove(entry.checkpoints, index)
            removed = true
        end
    elseif KINDS[kind] and entry[kind] then
        entry[kind] = nil
        removed = true
    end

    if not removed then return false, 'ponto nao encontrado' end

    countAll()
    if not persist() then return false, 'falha ao gravar points.json' end

    if kind == 'start' or kind == 'finish' then
        applyGeometry(track)
    end

    broadcast()
    print(('[srv1_arrancada] ponto %s removido de %s'):format(kind, track))
    return true, 'ponto removido'
end

---Ponto efetivo de uma finalidade (com fallback para a geometria da pista).
function Points.get(track, kind)
    local t = data[track]
    if t and t[kind] then return t[kind] end
    return nil
end

load()

lib.callback.register('srv1_arrancada:pointsList', function(src)
    if not IsPlayerAceAllowed(src, 'srv1.pista') and not IsPlayerAceAllowed(src, 'srv1.arrancada') then
        return nil
    end
    return Points.all()
end)
