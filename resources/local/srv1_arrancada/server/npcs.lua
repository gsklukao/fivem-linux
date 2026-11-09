-- server/npcs.lua — NPCs de operação editáveis pelo painel.
-- Os NPCs de config.lua continuam sendo a base; o que o staff muda fica em
-- data/npcs.json (overrides, removidos e adicionados) e é aplicado em todos.

NPCS = {}

local RES = GetCurrentResourceName()
local FILE = 'data/npcs.json'
local MAX = 100
local ROLES = {
    ticket = 'Bilheteria',
    bookie = 'Apostas',
    cashier = 'Caixa',
    inspector = 'Vistoria',
    crowd = 'Torcida',
}

local state = {
    version = 1,
    overrides = {},
    removed = {},
    added = {},
    nextId = 1,
}

local function copy(value)
    if type(value) ~= 'table' then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = copy(v) end
    return out
end

local function cleanModel(value)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('%s+', '')
    if #value < 1 or #value > 40 then return nil end
    if not value:match('^[%w_%-%.]+$') then return nil end
    return value
end

local function cleanLabel(value)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('[\r\n\t]', ' '):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if value == '' then return nil end
    return value:sub(1, 40)
end

local function cleanRole(value)
    if value == nil or value == '' then return 'crowd' end
    if type(value) ~= 'string' then return nil end
    value = value:lower()
    if not ROLES[value] then return nil end
    return value
end

local function cleanCoords(x, y, z)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y or not z then return nil end
    if x < -10000 or x > 10000 or y < -10000 or y > 10000 then return nil end
    if z < -100 or z > 500 then return nil end
    return x, y, z
end

local function cleanHeading(value)
    local h = tonumber(value) or 0.0
    h = h % 360.0
    if h < 0 then h = h + 360.0 end
    return h
end

local function save()
    local ok = SaveResourceFile(RES, FILE, json.encode(state), -1)
    if not ok then
        print(('[srv1_arrancada] falha ao salvar %s'):format(FILE))
    end
end

local function trackPoint(cfg)
    if not cfg.track or cfg.d == nil then return nil end
    local ok, p = pcall(function()
        return Geometry.trackPoint(cfg.track, cfg.d, cfg.l or 0.0)
    end)
    if ok and p then return p.x, p.y, p.z end
    return nil
end

local function trackHeading(cfg)
    if not cfg.track then return nil end
    local ok, t = pcall(function()
        return trackInfo(cfg.track)
    end)
    if ok and t then return (360.0 - (t.bearing or 0.0) + (cfg.face or 0.0)) % 360.0 end
    return nil
end

local function resolve(cfg, override)
    override = override or {}
    local x, y, z = cleanCoords(
        override.x ~= nil and override.x or cfg.x,
        override.y ~= nil and override.y or cfg.y,
        override.z ~= nil and override.z or cfg.z
    )
    if not x then x, y, z = trackPoint(cfg) end
    local heading = override.heading and cleanHeading(override.heading) or trackHeading(cfg) or cleanHeading(cfg.heading)
    return x, y, z, heading
end

local function findBase(id)
    for _, cfg in ipairs(Arrancada.npcs or {}) do
        if cfg.id == id then return cfg end
    end
    return nil
end

local function findAdded(id)
    for index, cfg in ipairs(state.added) do
        if cfg.id == id then return cfg, index end
    end
    return nil, nil
end

local function entryOf(cfg, source, override, removed)
    local o = override or {}
    local x, y, z, heading = resolve(cfg, o)
    return {
        id = cfg.id,
        source = source,
        track = o.track or cfg.track,
        label = o.label or cfg.label or cfg.id,
        role = o.role or cfg.role or 'crowd',
        model = o.model or cfg.model,
        x = x, y = y, z = z,
        heading = heading,
        scenario = o.scenario or cfg.scenario,
        removed = removed == true,
    }
end

function NPCS.snapshot()
    local list = {}

    for _, cfg in ipairs(Arrancada.npcs or {}) do
        local override = state.overrides[cfg.id] or {}
        list[#list + 1] = entryOf(cfg, 'config', override, state.removed[cfg.id])
    end

    for _, cfg in ipairs(state.added) do
        list[#list + 1] = entryOf(cfg, 'added', nil, false)
    end

    table.sort(list, function(a, b)
        local ta, tb = tostring(a.track or 'zz'), tostring(b.track or 'zz')
        if ta == tb then return tostring(a.label) < tostring(b.label) end
        return ta < tb
    end)

    return list
end

function NPCS.effective()
    local list = {}
    for _, npc in ipairs(NPCS.snapshot()) do
        if not npc.removed and npc.x and npc.y and npc.z and npc.model then
            list[#list + 1] = {
                id = npc.id,
                track = npc.track,
                label = npc.label,
                role = npc.role,
                model = npc.model,
                x = npc.x, y = npc.y, z = npc.z,
                heading = npc.heading or 0.0,
                scenario = npc.scenario,
            }
        end
    end
    return list
end

function NPCS.broadcast()
    TriggerClientEvent('srv1_arrancada:npcs', -1, NPCS.effective())
end

local function patchFor(data)
    local patch = {}
    if data.model ~= nil then
        patch.model = cleanModel(data.model)
        if not patch.model then return nil, 'modelo invalido' end
    end
    if data.label ~= nil then
        patch.label = cleanLabel(data.label)
        if not patch.label then return nil, 'label invalido' end
    end
    if data.role ~= nil then
        patch.role = cleanRole(data.role)
        if not patch.role then return nil, 'funcao invalida' end
    end
    if data.x ~= nil or data.y ~= nil or data.z ~= nil then
        local x, y, z = cleanCoords(data.x, data.y, data.z)
        if not x then return nil, 'coordenadas invalidas' end
        patch.x, patch.y, patch.z = x, y, z
    end
    if data.heading ~= nil then
        patch.heading = cleanHeading(data.heading)
    end
    return patch
end

function NPCS.apply(action, data)
    data = type(data) == 'table' and data or {}

    if action == 'add' then
        if #state.added >= MAX then return false, 'limite de NPCs' end

        local model = cleanModel(data.model)
        local label = cleanLabel(data.label)
        local role = cleanRole(data.role)
        local x, y, z = cleanCoords(data.x, data.y, data.z)
        if not model or not label or not role or not x then
            return false, 'dados do NPC invalidos'
        end

        local id = 'npc_' .. state.nextId
        state.nextId = state.nextId + 1
        state.added[#state.added + 1] = {
            id = id,
            model = model,
            label = label,
            role = role,
            track = data.track,
            x = x, y = y, z = z,
            heading = cleanHeading(data.heading),
        }
    elseif action == 'update' then
        local id = tostring(data.id or '')
        local base = findBase(id)
        local added = findAdded(id)
        if not base and not added then return false, 'NPC nao existe' end

        local patch, err = patchFor(data)
        if not patch then return false, err end

        if base then
            local current = state.overrides[id] or {}
            for k, v in pairs(patch) do current[k] = v end
            state.overrides[id] = current
        else
            for k, v in pairs(patch) do added[k] = v end
        end
    elseif action == 'remove' then
        local id = tostring(data.id or '')
        local base = findBase(id)
        local added, index = findAdded(id)
        if base then
            state.removed[id] = true
        elseif added then
            table.remove(state.added, index)
        else
            return false, 'NPC nao existe'
        end
    elseif action == 'restore' then
        local id = tostring(data.id or '')
        if not findBase(id) then return false, 'NPC nao existe' end
        state.removed[id] = nil
    elseif action == 'delete' then
        local id = tostring(data.id or '')
        local added, index = findAdded(id)
        if not added then return false, 'so NPCs adicionados podem ser excluidos' end
        table.remove(state.added, index)
    elseif action == 'reset' then
        state = { version = 1, overrides = {}, removed = {}, added = {}, nextId = 1 }
    else
        return false, 'acao desconhecida'
    end

    save()
    NPCS.broadcast()
    return true, 'NPC salvo'
end

local function normalize(raw)
    local out = { version = 1, overrides = {}, removed = {}, added = {}, nextId = 1 }
    if type(raw) ~= 'table' then return out end

    if type(raw.overrides) == 'table' then
        for id, value in pairs(raw.overrides) do
            if type(value) == 'table' then
                local patch = patchFor(value)
                if patch and next(patch) then out.overrides[tostring(id)] = patch end
            end
        end
    end

    if type(raw.removed) == 'table' then
        for id, value in pairs(raw.removed) do
            if value == true then out.removed[tostring(id)] = true end
        end
    end

    if type(raw.added) == 'table' then
        for _, value in ipairs(raw.added) do
            if type(value) == 'table' and #out.added < MAX then
                local model = cleanModel(value.model)
                local label = cleanLabel(value.label)
                local role = cleanRole(value.role)
                local x, y, z = cleanCoords(value.x, value.y, value.z)
                if model and label and role and x then
                    out.added[#out.added + 1] = {
                        id = tostring(value.id or ('npc_' .. (#out.added + 1))),
                        model = model, label = label, role = role, track = value.track,
                        x = x, y = y, z = z, heading = cleanHeading(value.heading),
                    }
                end
            end
        end
    end

    out.nextId = math.max(tonumber(raw.nextId) or 1, #out.added + 1)
    return out
end

function NPCS.load()
    local raw = LoadResourceFile(RES, FILE)
    if raw and raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            state = normalize(decoded)
        else
            print('[srv1_arrancada] data/npcs.json invalido; usando config')
        end
    end
    save()
end

NPCS.load()
