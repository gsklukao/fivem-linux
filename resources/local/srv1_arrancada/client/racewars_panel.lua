-- client/racewars_panel.lua — ponte NUI do editor de mapa (aberto pela aba Mapa).

local R = Racewars
local isOpen = false
local currentState = nil
local staticCache = nil
local nuiReady = false

local function notify(message, kind)
    lib.notify({ title = 'RaceWars', description = message, type = kind or 'inform' })
end

local function staticData()
    if staticCache then return staticCache end

    local props = {}
    for i, p in ipairs(R.props or {}) do
        props[#props + 1] = { i, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8] }
    end

    local peds = {}
    for i, p in ipairs(R.peds or {}) do
        peds[#peds + 1] = { i, p[1], p[2], p[3], p[4], p[5], p[6] or '' }
    end

    local vehicles = {}
    for i, v in ipairs(R.vehicles or {}) do
        vehicles[#vehicles + 1] = { i, v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9] }
    end

    local cars = {}
    for model, car in pairs(Cars or {}) do
        if type(car) == 'table' then
            cars[#cars + 1] = {
                model = model,
                label = car.label or model,
                power = car.power or 0,
                weight = car.weight or 0,
                drive = car.drive or 'RWD',
                class = car.class or 'street',
                group = car.group or 'potente',
            }
        end
    end
    table.sort(cars, function(a, b)
        if a.group == b.group then return a.power > b.power end
        return a.group < b.group
    end)

    staticCache = {
        venue = {
            label = R.venue.label,
            center = { x = R.venue.center.x, y = R.venue.center.y, z = R.venue.center.z },
            bounds = R.venue.bounds,
            streamRadius = R.venue.streamRadius,
            unloadRadius = R.venue.unloadRadius,
        },
        counts = {
            props = R.count or #props,
            peds = R.pedCount or #peds,
            vehicles = R.vehicleCount or #vehicles,
            cars = Cars and Cars.count or #cars,
            muscle = Cars and Cars.muscle or 0,
            powerful = Cars and Cars.powerful or 0,
        },
        props = props,
        peds = peds,
        vehicles = vehicles,
        cars = cars,
    }
    return staticCache
end

local function closePanel()
    isOpen = false
    RacewarsThumbs.setActive(false)
    SendNUIMessage({ action = 'close' })

    -- O painel da arrancada continua aberto por baixo do mapa: devolve o foco
    -- para ele em vez de soltar o mouse no jogo.
    if type(isArrancadaPanelOpen) == 'function' and isArrancadaPanelOpen() then
        SetNuiFocus(true, true)
    else
        SetNuiFocus(false, false)
    end
end

local function sendOpen(state)
    SendNUIMessage({ action = 'open', state = state, static = staticData() })
end

local function openPanel(state)
    currentState = state
    isOpen = true
    if type(restoreArrancadaPanel) == 'function' then restoreArrancadaPanel() end
    RacewarsThumbs.setActive(true)
    RacewarsClient.applyState(state)
    RacewarsExtras.applyState(state)
    SetNuiFocus(true, true)
    if nuiReady then
        sendOpen(state)
    else
        CreateThread(function()
            Wait(700)
            if isOpen and currentState == state then sendOpen(state) end
        end)
    end
end

local function requestOpen()
    local result = lib.callback.await('srv1_racewars:open', false)
    if not result or not result.ok then
        notify(result and result.msg or 'Sem permissao.', 'error')
        return false
    end
    openPanel(result.state)
    return true
end

-- Sem comando proprio: o painel da arrancada abre a aba Mapa do evento.
-- (O ACE tambem e o mesmo: srv1.arrancada / admin.)
function openRacewarsPanel()
    if RacewarsPlacement.isActive() then
        notify('Finalize a colocacao (Enter) ou cancele (Backspace).', 'error')
        return false
    end
    if isOpen then
        closePanel()
        return true
    end
    return requestOpen()
end

function closeRacewarsPanel()
    if isOpen then closePanel() end
end

function isRacewarsPanelOpen()
    return isOpen
end

-- A NUI avisa quando a pagina carregou; se o painel ja estava aberto, reenvia.
RegisterNUICallback('racewars:loaded', function(_, cb)
    nuiReady = true
    if isOpen and currentState then sendOpen(currentState) end
    cb({ ok = true })
end)

RegisterNUICallback('racewars:ready', function(_, cb)
    if not currentState then
        local result = lib.callback.await('srv1_racewars:open', false)
        if result and result.ok then currentState = result.state end
    end
    cb({ ok = currentState ~= nil, state = currentState, static = staticData() })
end)

RegisterNUICallback('racewars:close', function(_, cb)
    closePanel()
    cb({ ok = true })
end)

RegisterNUICallback('racewars:thumb', function(data, cb)
    local uri = RacewarsThumbs.get(data and data.model)
    cb({ ok = uri ~= nil, data = uri })
end)

RegisterNUICallback('racewars:placeProp', function(data, cb)
    local model = data and data.model
    if type(model) ~= 'string' or model == '' then
        cb({ ok = false, msg = 'Modelo invalido.' })
        return
    end

    closePanel()
    if type(hideArrancadaPanel) == 'function' then hideArrancadaPanel() end

    -- Se uma miniatura esta sendo capturada, espera a camera voltar.
    local deadline = GetGameTimer() + 5000
    while RacewarsThumbs.isBusy() and GetGameTimer() < deadline do
        Wait(50)
    end

    local ok, err = RacewarsPlacement.start(model, function(done, state, message)
        if state then currentState = state end
        if currentState then openPanel(currentState) end
        if message then notify(message, done and 'success' or 'error') end
    end)

    if not ok then
        if currentState then openPanel(currentState) end
        notify(err or 'Falha ao iniciar a colocacao.', 'error')
    end
    cb({ ok = ok, msg = err })
end)

RegisterNUICallback('racewars:mutate', function(data, cb)
    local mutation = data and data.mutation
    local result = lib.callback.await('srv1_racewars:mutate', false, mutation)
    if result and result.ok then currentState = result.state end
    cb(result or { ok = false, msg = 'Sem resposta do servidor.' })
end)

RegisterNUICallback('racewars:here', function(_, cb)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local x, y, z = coords.x, coords.y, coords.z

    -- Chao real sob o personagem (dentro do render); sem colisao, mantem o z.
    local found, gz = GetGroundZFor_3dCoord(x, y, z + 2.5, false)
    if found and gz and gz > -100.0 and math.abs(gz - z) < 50.0 then
        z = gz + 0.05
    end

    cb({ ok = true, x = x, y = y, z = z, heading = GetEntityHeading(ped) })
end)

RegisterNUICallback('racewars:teleport', function(data, cb)
    local x, y, z = tonumber(data and data.x), tonumber(data and data.y), tonumber(data and data.z)
    if not x or not y or not z then
        cb({ ok = false, msg = 'Coordenadas invalidas.' })
        return
    end
    local ped = PlayerPedId()
    local entity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped
    SetEntityCoordsNoOffset(entity, x, y, z + 0.5, false, false, false)
    cb({ ok = true })
end)

RegisterNUICallback('racewars:highlight', function(data, cb)
    cb({ ok = RacewarsClient.highlight(data and data.kind, data and data.uid) })
end)

RegisterNUICallback('racewars:preload', function(data, cb)
    local enabled = RacewarsClient.togglePreload(data and data.on)
    cb({ ok = true, preload = enabled })
end)

RegisterNUICallback('racewars:spawnCar', function(data, cb)
    local ok, message = RacewarsClient.spawnPreview(data and data.model)
    cb({ ok = ok, msg = message })
end)

RegisterNetEvent('srv1_racewars:state', function(newState)
    currentState = newState
    RacewarsClient.applyState(newState)
    RacewarsExtras.applyState(newState)
    if isOpen then
        SendNUIMessage({ action = 'state', state = newState })
    end
end)

CreateThread(function()
    while true do
        if isOpen then
            SendNUIMessage({ action = 'status', status = RacewarsClient.status() })
        end
        Wait(1000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    RacewarsThumbs.shutdown()
    RacewarsPlacement.cancel(true)
    if isOpen then SetNuiFocus(false, false) end
end)
