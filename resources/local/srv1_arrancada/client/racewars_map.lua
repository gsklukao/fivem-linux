-- client/map.lua — streaming local do mapa (props, peds e carros do show).
-- Entidades são locais (não networked): todo cliente vê o mesmo mapa, sem
-- gastar entity id do servidor. O estado (overrides/removidos) vem do server.

RacewarsClient = {}

local R = Racewars
local state = nil
local defs = { props = {}, peds = {}, vehicles = {} }
local index = { props = {}, peds = {}, vehicles = {} }
local spawned = { props = {}, peds = {}, vehicles = {} }
local failed = {}
local attempts = {}
local pendingDeadline = {}
local forcePreload = false
local highlight = nil
local lastMapVersion = nil
local preview = nil

local function notify(message, kind)
    lib.notify({ title = 'RaceWars', description = message, type = kind or 'inform' })
end

local function count(tbl)
    local n = 0
    for _ in pairs(tbl) do n = n + 1 end
    return n
end

local function modelKey(def)
    return def.uid .. '|' .. def.model
end

local function quatFor(heading, qx, qy, qz, qw)
    if qx and qy and qz and qw then return qx, qy, qz, qw end
    local r = math.rad((heading or 0.0) % 360.0) * 0.5
    return 0.0, 0.0, math.sin(r), math.cos(r)
end

local function addDef(kind, def)
    defs[kind][#defs[kind] + 1] = def
    index[kind][def.uid] = def
end

local function buildDefs()
    defs = { props = {}, peds = {}, vehicles = {} }
    index = { props = {}, peds = {}, vehicles = {} }
    if not state then return end

    for i, p in ipairs(R.props or {}) do
        if not state.props.removed[i] then
            local o = state.props.overrides[i] or {}
            addDef('props', {
                uid = 'p' .. i,
                model = o.model or p[1],
                x = o.x or p[2], y = o.y or p[3], z = o.z or p[4],
                qx = o.qx or p[5], qy = o.qy or p[6], qz = o.qz or p[7], qw = o.qw or p[8],
            })
        end
    end
    for j, a in ipairs(state.props.added or {}) do
        local qx, qy, qz, qw = quatFor(a.heading, a.qx, a.qy, a.qz, a.qw)
        addDef('props', {
            uid = 'pa' .. j, model = a.model,
            x = a.x, y = a.y, z = a.z,
            qx = qx, qy = qy, qz = qz, qw = qw,
        })
    end

    for i, p in ipairs(R.peds or {}) do
        if not state.peds.removed[i] then
            local o = state.peds.overrides[i] or {}
            addDef('peds', {
                uid = 'n' .. i,
                model = o.model or p[1],
                x = o.x or p[2], y = o.y or p[3], z = o.z or p[4],
                heading = o.heading or p[5],
                scenario = o.scenario or p[6] or '',
            })
        end
    end
    for j, a in ipairs(state.peds.added or {}) do
        addDef('peds', {
            uid = 'na' .. j, model = a.model,
            x = a.x, y = a.y, z = a.z,
            heading = a.heading or 0.0,
            scenario = a.scenario or '',
        })
    end

    for i, v in ipairs(R.vehicles or {}) do
        if not state.vehicles.removed[i] then
            local o = state.vehicles.overrides[i] or {}
            local qx, qy, qz, qw = quatFor(o.heading or v[5], o.qx or v[6], o.qy or v[7], o.qz or v[8], o.qw or v[9])
            addDef('vehicles', {
                uid = 'v' .. i,
                model = o.model or v[1],
                x = o.x or v[2], y = o.y or v[3], z = o.z or v[4],
                heading = o.heading or v[5],
                qx = qx, qy = qy, qz = qz, qw = qw,
            })
        end
    end
    for j, a in ipairs(state.vehicles.added or {}) do
        local qx, qy, qz, qw = quatFor(a.heading, a.qx, a.qy, a.qz, a.qw)
        addDef('vehicles', {
            uid = 'va' .. j, model = a.model,
            x = a.x, y = a.y, z = a.z,
            heading = a.heading or 0.0,
            qx = qx, qy = qy, qz = qz, qw = qw,
        })
    end
end

local function clearKind(kind)
    for uid, entity in pairs(spawned[kind]) do
        if DoesEntityExist(entity) then DeleteEntity(entity) end
        spawned[kind][uid] = nil
    end
end

local function clearAll()
    clearKind('props')
    clearKind('peds')
    clearKind('vehicles')
end

local function bump(def)
    local key = modelKey(def)
    attempts[key] = (attempts[key] or 0) + 1
    if attempts[key] >= 5 then failed[key] = true end
end

local function spawnProp(def)
    local key = modelKey(def)
    if failed[key] then return false, false end

    local hash = GetHashKey(def.model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        failed[key] = true
        return false, false
    end
    if not HasModelLoaded(hash) then
        local deadline = pendingDeadline[key]
        if not deadline then
            pendingDeadline[key] = GetGameTimer() + 3000
        elseif GetGameTimer() > deadline then
            failed[key] = true
            return false, false
        end
        RequestModel(hash)
        return false, true
    end
    pendingDeadline[key] = nil

    local entity = CreateObject(hash, def.x, def.y, def.z, false, false, false)
    if entity == 0 then
        bump(def)
        return false, false
    end

    SetEntityQuaternion(entity, def.qx, def.qy, def.qz, def.qw)
    SetEntityAsMissionEntity(entity, true, true)
    FreezeEntityPosition(entity, true)
    SetEntityInvincible(entity, true)
    SetEntityCanBeDamaged(entity, false)
    SetModelAsNoLongerNeeded(hash)

    spawned.props[def.uid] = entity
    return true, false
end

local function spawnPed(def)
    local key = modelKey(def)
    if failed[key] then return false, false end

    local hash = GetHashKey(def.model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        failed[key] = true
        return false, false
    end
    if not HasModelLoaded(hash) then
        local deadline = pendingDeadline[key]
        if not deadline then
            pendingDeadline[key] = GetGameTimer() + 3000
        elseif GetGameTimer() > deadline then
            failed[key] = true
            return false, false
        end
        RequestModel(hash)
        return false, true
    end
    pendingDeadline[key] = nil

    -- Colisao primeiro: sem isso PlaceObjectOnGroundProperly devolve o z do Map
    -- Editor e o ped fica flutuando quando o ponto esta longe do jogador.
    RequestCollisionAtCoord(def.x, def.y, def.z)

    local ground
    local found, gz = GetGroundZFor_3dCoord(def.x, def.y, def.z + 60.0, false)
    if found and gz and gz > -100.0 then ground = gz end

    local entity = CreatePed(4, hash, def.x, def.y, ground or def.z, def.heading or 0.0, false, false)
    if entity == 0 then
        bump(def)
        return false, false
    end

    if ground then
        SetEntityCoordsNoOffset(entity, def.x, def.y, ground + 0.1, false, false, false)
    elseif not PlaceObjectOnGroundProperly(entity) then
        SetEntityCoordsNoOffset(entity, def.x, def.y, def.z - 1.0, false, false, false)
    end

    local height = GetEntityHeightAboveGround(entity)
    if height and height > 3.0 then
        DeleteEntity(entity)
        failed[key] = true
        return false, false
    end
    SetEntityHeading(entity, def.heading or 0.0)
    SetEntityAsMissionEntity(entity, true, true)
    SetPedDefaultComponentVariation(entity)
    SetEntityInvincible(entity, true)
    SetBlockingOfNonTemporaryEvents(entity, true)
    SetPedCanRagdoll(entity, false)
    SetPedFleeAttributes(entity, 0, false)
    SetPedKeepTask(entity, true)
    FreezeEntityPosition(entity, true)

    if def.scenario and def.scenario ~= '' then
        TaskStartScenarioInPlace(entity, def.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(hash)
    spawned.peds[def.uid] = entity
    return true, false
end

local function spawnVehicle(def)
    local key = modelKey(def)
    if failed[key] then return false, false end

    local hash = GetHashKey(def.model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        failed[key] = true
        return false, false
    end
    if not HasModelLoaded(hash) then
        local deadline = pendingDeadline[key]
        if not deadline then
            pendingDeadline[key] = GetGameTimer() + 3000
        elseif GetGameTimer() > deadline then
            failed[key] = true
            return false, false
        end
        RequestModel(hash)
        return false, true
    end
    pendingDeadline[key] = nil

    local entity = CreateVehicle(hash, def.x, def.y, def.z, def.heading or 0.0, false, false)
    if entity == 0 then
        bump(def)
        return false, false
    end

    SetEntityQuaternion(entity, def.qx, def.qy, def.qz, def.qw)
    if not SetVehicleOnGroundProperly(entity) then
        SetEntityCoordsNoOffset(entity, def.x, def.y, def.z - 0.5, false, false, false)
    end
    SetEntityHeading(entity, def.heading or 0.0)
    SetEntityAsMissionEntity(entity, true, true)
    FreezeEntityPosition(entity, true)
    SetEntityInvincible(entity, true)
    SetVehicleEngineOn(entity, false, true, true)
    SetVehicleUndriveable(entity, true)
    SetVehicleDoorsLocked(entity, 2)
    SetModelAsNoLongerNeeded(hash)

    spawned.vehicles[def.uid] = entity
    return true, false
end

local spawners = { props = spawnProp, peds = spawnPed, vehicles = spawnVehicle }

local function updateSpawning()
    if not state then return 0, 0 end

    local settings = state.settings
    local player = GetEntityCoords(PlayerPedId())
    -- Teto baixo por tick: 25 entidades por frame causava hitch na chegada.
    local budget = math.max(1, math.min(10, math.floor(settings.spawnBudget or 10)))
    local stream2 = (settings.streamRadius or 400.0) ^ 2
    local unload2 = (settings.unloadRadius or 460.0) ^ 2

    -- Peds sao o que mais pesa (IA + scenario). So nascem perto do jogador,
    -- mesmo com o cenario inteiro carregado.
    local pedRadius = tonumber(settings.pedRadius) or 150.0
    local pedStream2 = pedRadius ^ 2
    local pedUnload2 = (pedRadius + 60.0) ^ 2

    local created, pending = 0, 0
    local force = forcePreload

    local order = {
        { 'props', 'spawnProps' },
        { 'peds', 'spawnPeds' },
        { 'vehicles', 'spawnVehicles' },
    }

    for _, spec in ipairs(order) do
        local kind, toggle = spec[1], spec[2]
        local kindStream2 = kind == 'peds' and pedStream2 or stream2
        local kindUnload2 = kind == 'peds' and pedUnload2 or unload2

        if not settings[toggle] then
            clearKind(kind)
        else
            for _, def in ipairs(defs[kind]) do
                local entity = spawned[kind][def.uid]
                if entity and not DoesEntityExist(entity) then
                    spawned[kind][def.uid] = nil
                    entity = nil
                end

                local dx, dy, dz = def.x - player.x, def.y - player.y, def.z - player.z
                local distance2 = dx * dx + dy * dy + dz * dz

                if entity and not force and distance2 > kindUnload2 then
                    DeleteEntity(entity)
                    spawned[kind][def.uid] = nil
                elseif not entity and (force or distance2 <= kindStream2) and not failed[modelKey(def)] then
                    if created >= budget then break end
                    local ok, requested = spawners[kind](def)
                    if ok then
                        created = created + 1
                    elseif requested then
                        pending = pending + 1
                    end
                end
            end
        end
        if created >= budget then break end
    end

    return created, pending
end

local function requestState()
    TriggerServerEvent('srv1_racewars:requestState')
end

CreateThread(function()
    Wait(600)
    for _ = 1, 5 do
        if state then return end
        requestState()
        Wait(2000)
    end

    -- Se o primeiro pacote se perdeu, tenta de novo sem floodar.
    while not state do
        Wait(15000)
        if not state then requestState() end
    end
end)

CreateThread(function()
    while true do
        if not state then
            Wait(500)
        elseif not state.settings.enabled then
            clearAll()
            Wait(1000)
        else
            local settings = state.settings
            local player = GetEntityCoords(PlayerPedId())
            local center = R.venue.center
            local distance = #(player - center)

            if forcePreload and distance > 2000.0 then
                forcePreload = false
                notify('Preload desligado: voce saiu da area do evento.')
            end

            if forcePreload or distance <= (settings.unloadRadius + 200.0) then
                local created, pending = updateSpawning()
                Wait((created > 0 or pending > 0) and 60 or 250)
            else
                if count(spawned.props) + count(spawned.peds) + count(spawned.vehicles) > 0 then
                    clearAll()
                end
                Wait(1000)
            end
        end
    end
end)

-- Destaque de um prop/ped/veiculo por 15s (usado pelo painel).
CreateThread(function()
    while true do
        if highlight and GetGameTimer() < highlight.expires then
            local def = index[highlight.kind] and index[highlight.kind][highlight.uid]
            if def then
                DrawMarker(1, def.x, def.y, def.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    1.5, 1.5, 2.5, 255, 130, 20, 120, false, true, 2, false, nil, nil, false)
            end
            Wait(0)
        else
            highlight = nil
            Wait(250)
        end
    end
end)

function RacewarsClient.applyState(newState)
    if type(newState) ~= 'table' then return end

    state = newState
    local version = tonumber(state.mapVersion) or 0
    if lastMapVersion == nil or version ~= lastMapVersion then
        lastMapVersion = version
        clearAll()
        buildDefs()
    end
end

function RacewarsClient.status()
    local settings = state and state.settings or {}
    return {
        props = count(spawned.props),
        peds = count(spawned.peds),
        vehicles = count(spawned.vehicles),
        totalProps = #defs.props,
        totalPeds = #defs.peds,
        totalVehicles = #defs.vehicles,
        preload = forcePreload,
        enabled = settings.enabled ~= false,
    }
end

function RacewarsClient.togglePreload(force)
    if force == nil then force = not forcePreload end
    forcePreload = force
    notify(force and 'Precarregando o mapa inteiro...' or 'Preload desligado.')
    return forcePreload
end

function RacewarsClient.highlight(kind, uid)
    if not index[kind] or not index[kind][uid] then return false end
    highlight = { kind = kind, uid = uid, expires = GetGameTimer() + 15000 }
    return true
end

function RacewarsClient.teleportVenue()
    local center = R.venue.center
    local ped = PlayerPedId()
    local entity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped
    SetEntityCoordsNoOffset(entity, center.x, center.y, center.z + 0.5, false, false, false)
    SetEntityHeading(entity, 0.0)
    notify('Teleportado para o centro do RaceWars.')
    return true
end

function RacewarsClient.spawnPreview(model)
    if not Cars or not Cars[model] then
        return false, 'Carro fora da lista de permitidos.'
    end

    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        return false, 'Modelo invalido.'
    end

    RequestModel(hash)
    local deadline = GetGameTimer() + 1500
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then
        return false, 'Modelo nao carregou.'
    end

    if preview and DoesEntityExist(preview) then DeleteEntity(preview) end

    local ped = PlayerPedId()
    local p = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped) + 180.0
    preview = CreateVehicle(hash, p.x, p.y, p.z, heading, false, false)
    if preview == 0 then
        SetModelAsNoLongerNeeded(hash)
        return false, 'Falha ao criar o veiculo.'
    end

    if not SetVehicleOnGroundProperly(preview) then
        SetEntityCoordsNoOffset(preview, p.x, p.y, p.z - 0.5, false, false, false)
    end
    SetEntityAsMissionEntity(preview, true, true)
    SetVehicleNumberPlateText(preview, 'RWARS')
    SetVehicleEngineOn(preview, false, true, true)
    SetModelAsNoLongerNeeded(hash)
    return true, ('%s spawnado (preview).'):format(Cars[model].label or model)
end

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    clearAll()
    if preview and DoesEntityExist(preview) then DeleteEntity(preview) end
end)
