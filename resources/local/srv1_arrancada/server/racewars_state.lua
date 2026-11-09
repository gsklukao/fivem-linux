-- server/state.lua — estado do evento (overrides, blips, textos) + persistência.
-- Tudo que a NUI manda passa por aqui; o cliente nunca decide preço/permissão.

RacewarsState = {}

local RES = GetCurrentResourceName()
local FILE = 'data/racewars.json'
local D = Racewars.defaults
local L = Racewars.limits

local state = nil

local function copy(value)
    if type(value) ~= 'table' then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = copy(v) end
    return out
end

local function clamp(n, lo, hi, fallback)
    n = tonumber(n)
    if not n or n ~= n then return fallback end
    if n < lo then return lo end
    if n > hi then return hi end
    return n
end

local function asBool(value, fallback)
    if type(value) == 'boolean' then return value end
    return fallback
end

local function cleanText(value, max)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('[\r\n\t]', ' '):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if value == '' then return nil end
    if #value > max then value = value:sub(1, max) end
    return value
end

local function cleanModel(value)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('%s+', '')
    if #value < 1 or #value > 40 then return nil end
    if not value:match('^[%w_%-%.]+$') then return nil end
    return value
end

local function cleanScenario(value)
    if value == nil or value == '' then return '' end
    if type(value) ~= 'string' then return nil end
    value = value:gsub('%s+', '')
    if #value > 60 then return nil end
    if not value:match('^[%w_%-%.]+$') then return nil end
    return value
end

local function normHeading(value)
    local h = tonumber(value) or 0.0
    h = h % 360.0
    if h < 0 then h = h + 360.0 end
    return h
end

local function quatFromHeading(heading)
    local r = math.rad(normHeading(heading)) * 0.5
    return 0.0, 0.0, math.sin(r), math.cos(r)
end

local function validCoords(x, y, z)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y or not z then return nil end
    local b = Racewars.venue.bounds
    if x < b.minX - 400 or x > b.maxX + 400 then return nil end
    if y < b.minY - 400 or y > b.maxY + 400 then return nil end
    if z < -100 or z > 400 then return nil end
    return x, y, z
end

local function countOf(kind)
    if kind == 'props' then return Racewars.count or 0 end
    if kind == 'peds' then return Racewars.pedCount or 0 end
    if kind == 'vehicles' then return Racewars.vehicleCount or 0 end
    return 0
end

local function isKind(kind)
    return kind == 'props' or kind == 'peds' or kind == 'vehicles'
end

local function emptyBucket()
    return { removed = {}, overrides = {}, added = {} }
end

local function defaultState()
    local s = {
        version = 1,
        mapVersion = 1,
        settings = copy(D.settings),
        props = emptyBucket(),
        peds = emptyBucket(),
        vehicles = emptyBucket(),
        blips = {},
        texts = {},
        nextId = 1,
    }

    local b = D.blip
    s.blips[1] = {
        id = 1, label = b.label, x = b.x, y = b.y, z = b.z,
        sprite = b.sprite, color = b.color, scale = b.scale, enabled = true,
    }

    local t = D.text
    s.texts[1] = {
        id = 2, text = t.text, x = t.x, y = t.y, z = t.z,
        range = t.range, size = t.size, r = t.r, g = t.g, b = t.b, a = t.a, enabled = true,
    }

    s.nextId = 3
    return s
end

local function save()
    local raw = json.encode(state)
    local ok = SaveResourceFile(RES, FILE, raw, -1)
    if not ok then
        print(('[srv1_arrancada/map] falha ao salvar %s (diretorio data/ existe?)'):format(FILE))
    end
end

-- Junta settings carregados com os padrões, aplicando limites.
local function normalizeSettings(raw)
    local out = copy(D.settings)
    if type(raw) ~= 'table' then return out end

    for _, key in ipairs({ 'enabled', 'spawnProps', 'spawnPeds', 'spawnVehicles' }) do
        if raw[key] ~= nil then out[key] = asBool(raw[key], out[key]) end
    end

    out.streamRadius = clamp(raw.streamRadius, L.streamRadius[1], L.streamRadius[2], out.streamRadius)
    out.unloadRadius = clamp(raw.unloadRadius, L.unloadRadius[1], L.unloadRadius[2], out.unloadRadius)
    out.spawnBudget = math.floor(clamp(raw.spawnBudget, L.spawnBudget[1], L.spawnBudget[2], out.spawnBudget))
    if out.unloadRadius < out.streamRadius + 10 then
        out.unloadRadius = math.min(L.unloadRadius[2], out.streamRadius + 60)
    end
    return out
end

local function sanitizeAdded(kind, entry)
    if type(entry) ~= 'table' then return nil end
    local model = cleanModel(entry.model)
    local x, y, z = validCoords(entry.x, entry.y, entry.z)
    if not model or not x then return nil end

    local out = { model = model, x = x, y = y, z = z }
    if kind == 'peds' then
        out.heading = normHeading(entry.heading)
        out.scenario = cleanScenario(entry.scenario) or ''
    else
        local qx, qy, qz, qw = tonumber(entry.qx), tonumber(entry.qy), tonumber(entry.qz), tonumber(entry.qw)
        if qx and qy and qz and qw then
            out.qx, out.qy, out.qz, out.qw = qx, qy, qz, qw
            out.heading = normHeading(entry.heading)
        else
            out.heading = normHeading(entry.heading)
            out.qx, out.qy, out.qz, out.qw = quatFromHeading(out.heading)
        end
    end
    return out
end

local function sanitizeOverride(kind, entry)
    if type(entry) ~= 'table' then return nil end
    local out = {}
    if entry.model ~= nil then
        out.model = cleanModel(entry.model)
        if not out.model then return nil end
    end
    if entry.x ~= nil or entry.y ~= nil or entry.z ~= nil then
        local x, y, z = validCoords(entry.x, entry.y, entry.z)
        if not x then return nil end
        out.x, out.y, out.z = x, y, z
    end
    if kind == 'peds' then
        if entry.heading ~= nil then out.heading = normHeading(entry.heading) end
        if entry.scenario ~= nil then out.scenario = cleanScenario(entry.scenario) or '' end
    else
        local qx, qy, qz, qw = tonumber(entry.qx), tonumber(entry.qy), tonumber(entry.qz), tonumber(entry.qw)
        if qx and qy and qz and qw then
            out.qx, out.qy, out.qz, out.qw = qx, qy, qz, qw
        elseif entry.heading ~= nil then
            out.heading = normHeading(entry.heading)
            out.qx, out.qy, out.qz, out.qw = quatFromHeading(out.heading)
        end
    end
    return out
end

local function restoreBucket(kind, raw)
    local bucket = emptyBucket()
    if type(raw) ~= 'table' then return bucket end

    local max = countOf(kind)
    if type(raw.removed) == 'table' then
        for id, value in pairs(raw.removed) do
            id = tonumber(id)
            if value == true and id and id >= 1 and id <= max then bucket.removed[id] = true end
        end
    end
    if type(raw.overrides) == 'table' then
        for id, entry in pairs(raw.overrides) do
            id = tonumber(id)
            if id and id >= 1 and id <= max then
                local clean = sanitizeOverride(kind, entry)
                if clean and next(clean) then bucket.overrides[id] = clean end
            end
        end
    end
    if type(raw.added) == 'table' then
        for _, entry in ipairs(raw.added) do
            local clean = sanitizeAdded(kind, entry)
            if clean then bucket.added[#bucket.added + 1] = clean end
        end
    end
    return bucket
end

local function sanitizeBlip(entry, base)
    base = base or {}
    local label = cleanText(entry.label, 40) or base.label or 'RaceWars'
    local x, y, z = validCoords(
        entry.x ~= nil and entry.x or base.x,
        entry.y ~= nil and entry.y or base.y,
        entry.z ~= nil and entry.z or base.z
    )
    if not x then return nil end
    return {
        label = label,
        x = x, y = y, z = z,
        sprite = math.floor(clamp(entry.sprite, 1, 900, base.sprite or 315)),
        color = math.floor(clamp(entry.color, 0, 90, base.color or 1)),
        scale = clamp(entry.scale, 0.1, 2.0, base.scale or 0.9),
        enabled = asBool(entry.enabled, base.enabled ~= false),
    }
end

local function sanitizeText(entry, base)
    base = base or {}
    local text = cleanText(entry.text, 80) or base.text
    if not text then return nil end
    local x, y, z = validCoords(
        entry.x ~= nil and entry.x or base.x,
        entry.y ~= nil and entry.y or base.y,
        entry.z ~= nil and entry.z or base.z
    )
    if not x then return nil end
    return {
        text = text,
        x = x, y = y, z = z,
        range = clamp(entry.range, 5, 200, base.range or 50),
        size = clamp(entry.size, 0.1, 2.0, base.size or 0.55),
        r = math.floor(clamp(entry.r, 0, 255, base.r or 255)),
        g = math.floor(clamp(entry.g, 0, 255, base.g or 140)),
        b = math.floor(clamp(entry.b, 0, 255, base.b or 40)),
        a = math.floor(clamp(entry.a, 0, 255, base.a or 255)),
        enabled = asBool(entry.enabled, base.enabled ~= false),
    }
end

local function normalize(raw)
    if type(raw) ~= 'table' then return defaultState() end

    local s = {
        version = 1,
        mapVersion = tonumber(raw.mapVersion) or 1,
        settings = normalizeSettings(raw.settings),
        props = restoreBucket('props', raw.props),
        peds = restoreBucket('peds', raw.peds),
        vehicles = restoreBucket('vehicles', raw.vehicles),
        blips = {},
        texts = {},
        nextId = 1,
    }

    local used = {}
    if type(raw.blips) == 'table' then
        for _, entry in ipairs(raw.blips) do
            local clean = type(entry) == 'table' and sanitizeBlip(entry) or nil
            local id = type(entry) == 'table' and tonumber(entry.id) or nil
            if clean and id and id >= 1 and not used[id] then
                clean.id = math.floor(id)
                used[id] = true
                s.blips[#s.blips + 1] = clean
                if clean.id >= s.nextId then s.nextId = clean.id + 1 end
            end
        end
    end

    used = {}
    if type(raw.texts) == 'table' then
        for _, entry in ipairs(raw.texts) do
            local clean = type(entry) == 'table' and sanitizeText(entry) or nil
            local id = type(entry) == 'table' and tonumber(entry.id) or nil
            if clean and id and id >= 1 and not used[id] then
                clean.id = math.floor(id)
                used[id] = true
                s.texts[#s.texts + 1] = clean
                if clean.id >= s.nextId then s.nextId = clean.id + 1 end
            end
        end
    end

    if type(raw.blips) ~= 'table' and type(raw.texts) ~= 'table' then
        -- Estado antigo (sem as chaves): devolve os padrões.
        local d = defaultState()
        s.blips = d.blips
        s.texts = d.texts
        s.nextId = math.max(s.nextId, d.nextId)
    end

    return s
end

local function findById(list, id)
    id = tonumber(id)
    if not id then return nil, nil end
    for index, entry in ipairs(list) do
        if entry.id == id then return entry, index end
    end
    return nil, nil
end

local function applySettings(patch)
    if type(patch) ~= 'table' then return false, 'settings invalido' end
    local current = state.settings

    for _, key in ipairs({ 'enabled', 'spawnProps', 'spawnPeds', 'spawnVehicles' }) do
        if patch[key] ~= nil then current[key] = asBool(patch[key], current[key]) end
    end
    if patch.streamRadius ~= nil then
        current.streamRadius = clamp(patch.streamRadius, L.streamRadius[1], L.streamRadius[2], current.streamRadius)
    end
    if patch.unloadRadius ~= nil then
        current.unloadRadius = clamp(patch.unloadRadius, L.unloadRadius[1], L.unloadRadius[2], current.unloadRadius)
    end
    if patch.spawnBudget ~= nil then
        current.spawnBudget = math.floor(clamp(patch.spawnBudget, L.spawnBudget[1], L.spawnBudget[2], current.spawnBudget))
    end
    if current.unloadRadius < current.streamRadius + 10 then
        current.unloadRadius = math.min(L.unloadRadius[2], current.streamRadius + 60)
    end
    return true
end

local function edit(kind, scope, id, patch)
    if not isKind(kind) then return false, 'tipo invalido' end
    if type(patch) ~= 'table' then return false, 'patch invalido' end
    id = tonumber(id)
    local bucket = state[kind]

    if scope == 'map' then
        if not id or id < 1 or id > countOf(kind) then return false, 'id fora do mapa' end

        local clean = sanitizeOverride(kind, patch)
        if not clean then return false, 'coordenadas/modelo invalidos' end

        local current = bucket.overrides[id] or {}
        for k, v in pairs(clean) do current[k] = v end
        if next(current) then
            bucket.overrides[id] = current
        else
            bucket.overrides[id] = nil
        end

        if patch.removed ~= nil then
            bucket.removed[id] = patch.removed and true or nil
        end
        return true
    end

    if scope == 'added' then
        local entry = bucket.added[id]
        if not entry then return false, 'item adicionado nao existe' end

        if patch.removed == true then
            table.remove(bucket.added, id)
            return true
        end

        local clean = sanitizeOverride(kind, patch)
        if not clean then return false, 'coordenadas/modelo invalidos' end
        for k, v in pairs(clean) do entry[k] = v end
        return true
    end

    return false, 'escopo invalido'
end

local function add(kind, data)
    if not isKind(kind) then return false, 'tipo invalido' end
    if type(data) ~= 'table' then return false, 'dados invalidos' end

    local model = cleanModel(data.model)
    local x, y, z = validCoords(data.x, data.y, data.z)
    if not model or not x then return false, 'modelo/coordenadas invalidos' end

    local bucket = state[kind]
    local maxAdded = kind == 'props' and L.maxAddedProps
        or kind == 'peds' and L.maxAddedPeds
        or L.maxAddedVehicles
    if #bucket.added >= maxAdded then return false, 'limite de itens adicionados' end

    local entry = { model = model, x = x, y = y, z = z }
    if kind == 'peds' then
        entry.heading = normHeading(data.heading)
        entry.scenario = cleanScenario(data.scenario) or ''
    else
        entry.heading = normHeading(data.heading)
        local qx, qy, qz, qw = tonumber(data.qx), tonumber(data.qy), tonumber(data.qz), tonumber(data.qw)
        if qx and qy and qz and qw then
            entry.qx, entry.qy, entry.qz, entry.qw = qx, qy, qz, qw
        else
            entry.qx, entry.qy, entry.qz, entry.qw = quatFromHeading(entry.heading)
        end
    end

    bucket.added[#bucket.added + 1] = entry
    return true
end

local function deleteAdded(kind, id)
    if not isKind(kind) then return false, 'tipo invalido' end
    id = tonumber(id)
    local bucket = state[kind]
    if not id or not bucket.added[id] then return false, 'item adicionado nao existe' end
    table.remove(bucket.added, id)
    return true
end

local function addBlip(data)
    if type(data) ~= 'table' then return false, 'dados invalidos' end
    if #state.blips >= L.maxBlips then return false, 'limite de blips' end
    local clean = sanitizeBlip(data)
    if not clean then return false, 'blip invalido' end
    clean.id = state.nextId
    state.nextId = state.nextId + 1
    state.blips[#state.blips + 1] = clean
    return true
end

local function updateBlip(id, patch)
    local entry = findById(state.blips, id)
    if not entry or type(patch) ~= 'table' then return false, 'blip nao existe' end
    local clean = sanitizeBlip(patch, entry)
    if not clean then return false, 'blip invalido' end
    for k, v in pairs(clean) do entry[k] = v end
    return true
end

local function removeBlip(id)
    local entry, index = findById(state.blips, id)
    if not entry then return false, 'blip nao existe' end
    table.remove(state.blips, index)
    return true
end

local function addText(data)
    if type(data) ~= 'table' then return false, 'dados invalidos' end
    if #state.texts >= L.maxTexts then return false, 'limite de textos' end
    local clean = sanitizeText(data)
    if not clean then return false, 'texto invalido' end
    clean.id = state.nextId
    state.nextId = state.nextId + 1
    state.texts[#state.texts + 1] = clean
    return true
end

local function updateText(id, patch)
    local entry = findById(state.texts, id)
    if not entry or type(patch) ~= 'table' then return false, 'texto nao existe' end
    local clean = sanitizeText(patch, entry)
    if not clean then return false, 'texto invalido' end
    for k, v in pairs(clean) do entry[k] = v end
    return true
end

local function removeText(id)
    local entry, index = findById(state.texts, id)
    if not entry then return false, 'texto nao existe' end
    table.remove(state.texts, index)
    return true
end

function RacewarsState.load()
    local raw = LoadResourceFile(RES, FILE)
    if raw and raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            state = normalize(decoded)
        else
            print('[srv1_arrancada/map] data/racewars.json invalido; usando padroes')
            state = defaultState()
        end
    else
        state = defaultState()
    end
    save()
    return state
end

function RacewarsState.get()
    return state
end

function RacewarsState.apply(mutation)
    if type(mutation) ~= 'table' then return false, 'payload invalido' end
    local action = mutation.action
    local ok, err
    local mapChanged = false

    if action == 'settings' then
        ok, err = applySettings(mutation.patch)
        mapChanged = true
    elseif action == 'reset' then
        local previous = state.mapVersion or 1
        state = defaultState()
        state.mapVersion = previous + 1
        ok = true
        mapChanged = true
    elseif action == 'edit' then
        ok, err = edit(mutation.kind, mutation.scope, mutation.id, mutation.patch)
        mapChanged = true
    elseif action == 'add' then
        ok, err = add(mutation.kind, mutation.data)
        mapChanged = true
    elseif action == 'delete' then
        ok, err = deleteAdded(mutation.kind, mutation.id)
        mapChanged = true
    elseif action == 'blip.add' then
        ok, err = addBlip(mutation.data)
    elseif action == 'blip.update' then
        ok, err = updateBlip(mutation.id, mutation.patch)
    elseif action == 'blip.remove' then
        ok, err = removeBlip(mutation.id)
    elseif action == 'text.add' then
        ok, err = addText(mutation.data)
    elseif action == 'text.update' then
        ok, err = updateText(mutation.id, mutation.patch)
    elseif action == 'text.remove' then
        ok, err = removeText(mutation.id)
    else
        return false, 'acao desconhecida'
    end

    if not ok then return false, err or 'falha' end
    if mapChanged then
        state.mapVersion = (state.mapVersion or 1) + 1
    end
    save()
    return true
end
