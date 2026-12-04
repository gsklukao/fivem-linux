-- client/builder.lua — constrói a pista a partir do config paramétrico.
-- Props locais (isNetwork = false): cada cliente cria os mesmos objetos, sem custo de sync.
-- Construção idempotente, com cleanup em onResourceStop.

Builder = {}

local groups = { main = {}, preview = {} }
local building = false

local function targetBucket(opts)
    if opts and opts.preview then return groups.preview end
    return groups.main
end

local function add(list, model, d, l, rot, collision, dz)
    if not model then return end
    list[#list + 1] = {
        model = model,
        d = d or 0.0,
        l = l or 0.0,
        rot = rot or 0.0,
        collision = collision ~= false,
        dz = dz or 0.0,
    }
end

-- Achata o config em uma lista de posicionamentos.
local function collect(track)
    local list = {}

    for _, g in ipairs(track.gates or {}) do
        add(list, g.model, g.d, g.l, g.rot, g.collision, g.dz)
    end

    for _, e in ipairs(track.edges or {}) do
        local d = e.from
        while d <= (e.to + 0.001) do
            add(list, e.model, d, e.l, e.rot, e.collision, e.dz)
            if (e.l or 0.0) ~= 0.0 then
                add(list, e.model, d, -e.l, e.rot, e.collision, e.dz)
            end
            d = d + e.step
        end
    end

    for _, x in ipairs(track.extras or {}) do
        add(list, x.model, x.d, x.l, x.rot, x.collision, x.dz)
    end

    return list
end

-- Valida e carrega cada modelo uma única vez. Modelo inválido não derruba o resource.
local function prepare(list)
    local hashes = {}

    for _, it in ipairs(list) do
        if hashes[it.model] == nil then
            local hash = joaat(it.model)
            if IsModelValid(hash) then
                hashes[it.model] = hash
                RequestModel(hash)
            else
                hashes[it.model] = false
                print(('[srv1_arrancada] modelo invalido (ignorado): %s'):format(it.model))
            end
        end
    end

    local deadline = GetGameTimer() + 15000
    for model, hash in pairs(hashes) do
        if hash then
            while not HasModelLoaded(hash) and GetGameTimer() < deadline do
                Wait(10)
            end
            if not HasModelLoaded(hash) then
                hashes[model] = false
                print(('[srv1_arrancada] modelo nao carregou (ignorado): %s'):format(model))
            end
        end
    end

    return hashes
end

function Builder.build(track, opts)
    opts = opts or {}
    if building then
        print('[srv1_arrancada] build em andamento; ignorando chamada')
        return 0
    end

    building = true
    local list = collect(track)
    local hashes = prepare(list)
    local base = Geometry.rotation(track)
    local target = targetBucket(opts)
    local created = 0

    for i = 1, #list do
        local it = list[i]
        local hash = hashes[it.model]

        if hash and HasModelLoaded(hash) then
            local p = Geometry.point(track, it.d, it.l, it.dz)
            local obj = CreateObject(hash, p.x, p.y, p.z, false, false, false)

            if obj and obj ~= 0 then
                SetEntityRotation(obj, 0.0, 0.0, (base + it.rot) % 360.0, 2, true)
                PlaceObjectOnGroundProperly(obj)
                FreezeEntityPosition(obj, true)
                SetEntityCollision(obj, it.collision, it.collision)
                SetEntityAsMissionEntity(obj, true, true)
                target[#target + 1] = obj
                created = created + 1
            end
        end

        if i % 8 == 0 then Wait(0) end
    end

    for _, hash in pairs(hashes) do
        if hash then SetModelAsNoLongerNeeded(hash) end
    end

    building = false

    if not opts.silent then
        print(('[srv1_arrancada] %s: %d props'):format(track.label or track.id, created))
    end

    return created
end

function Builder.clear(preview)
    local list = preview and groups.preview or groups.main
    for i = #list, 1, -1 do
        local obj = list[i]
        if DoesEntityExist(obj) then DeleteObject(obj) end
        list[i] = nil
    end
end

function Builder.buildAll()
    Builder.clear(false)

    local ids = {}
    for id in pairs(Tracks) do ids[#ids + 1] = id end
    table.sort(ids)

    for _, id in ipairs(ids) do
        Builder.build(Tracks[id])
        Wait(100)
    end
end

CreateThread(function()
    if not (Arrancada.presets and Arrancada.presets.props) then return end

    -- Espera a calibração persistida chegar (data/calibration.json) para não
    -- construir o preset e reconstruir 1 s depois. Deadline: 5 s.
    local deadline = GetGameTimer() + 5000
    while not (Calibration and Calibration.ready) and GetGameTimer() < deadline do
        Wait(50)
    end
    Wait(200)
    Builder.buildAll()
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    Builder.clear(false)
    Builder.clear(true)
end)

-- API para o resource de corrida.
exports('getTrack', function(id)
    return Tracks[id]
end)

exports('getPoint', function(id, d, l, dz)
    local p = Geometry.trackPoint(id, d, l, dz)
    if not p then return nil end
    return { x = p.x, y = p.y, z = p.z }
end)

exports('getRotation', function(id)
    local track = Tracks[id]
    if not track then return 0.0 end
    return Geometry.rotation(track)
end)
