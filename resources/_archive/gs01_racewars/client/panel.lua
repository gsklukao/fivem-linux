-- client/panel.lua — ponte NUI, /racewars e comandos rápidos do admin.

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
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function sendOpen(state)
    SendNUIMessage({ action = 'open', state = state, static = staticData() })
end

local function openPanel(state)
    currentState = state
    isOpen = true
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

RegisterCommand('racewars', function(_, args)
    if RacewarsPlacement.isActive() then
        notify('Finalize a colocacao (Enter) ou cancele (Backspace).', 'error')
        return
    end

    if isOpen then
        closePanel()
        return
    end

    local sub = (args[1] or ''):lower()
    if sub == '' then
        requestOpen()
        return
    end

    local result = lib.callback.await('srv1_racewars:open', false)
    if not result or not result.ok then
        notify(result and result.msg or 'Sem permissao.', 'error')
        return
    end
    currentState = result.state

    if sub == 'tp' then
        RacewarsClient.teleportVenue()
    elseif sub == 'preload' then
        RacewarsClient.togglePreload()
    elseif sub == 'status' then
        local s = RacewarsClient.status()
        notify(('props %d/%d · peds %d/%d · veiculos %d/%d%s')
            :format(s.props, s.totalProps, s.peds, s.totalPeds, s.vehicles, s.totalVehicles,
                s.preload and ' · preload ON' or ''))
    else
        notify('Uso: /racewars [tp|preload|status]', 'error')
    end
end, false)

RegisterKeyMapping('racewars', 'Abrir painel RaceWars', 'keyboard', 'F6')

-- A NUI avisa quando a pagina carregou; se o painel ja estava aberto, reenvia.
RegisterNUICallback('loaded', function(_, cb)
    nuiReady = true
    if isOpen and currentState then sendOpen(currentState) end
    cb({ ok = true })
end)

RegisterNUICallback('ready', function(_, cb)
    if not currentState then
        local result = lib.callback.await('srv1_racewars:open', false)
        if result and result.ok then currentState = result.state end
    end
    cb({ ok = currentState ~= nil, state = currentState, static = staticData() })
end)

RegisterNUICallback('close', function(_, cb)
    closePanel()
    cb({ ok = true })
end)

RegisterNUICallback('thumb', function(data, cb)
    local uri = RacewarsThumbs.get(data and data.model)
    cb({ ok = uri ~= nil, data = uri })
end)

RegisterNUICallback('placeProp', function(data, cb)
    local model = data and data.model
    if type(model) ~= 'string' or model == '' then
        cb({ ok = false, msg = 'Modelo invalido.' })
        return
    end

    closePanel()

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

RegisterNUICallback('mutate', function(data, cb)
    local mutation = data and data.mutation
    local result = lib.callback.await('srv1_racewars:mutate', false, mutation)
    if result and result.ok then currentState = result.state end
    cb(result or { ok = false, msg = 'Sem resposta do servidor.' })
end)

RegisterNUICallback('here', function(_, cb)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local height = GetEntityHeightAboveGround(ped) or 0.0
    cb({
        ok = true,
        x = coords.x, y = coords.y, z = coords.z - height,
        heading = GetEntityHeading(ped),
    })
end)

RegisterNUICallback('teleport', function(data, cb)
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

RegisterNUICallback('highlight', function(data, cb)
    cb({ ok = RacewarsClient.highlight(data and data.kind, data and data.uid) })
end)

RegisterNUICallback('preload', function(data, cb)
    local enabled = RacewarsClient.togglePreload(data and data.on)
    cb({ ok = true, preload = enabled })
end)

RegisterNUICallback('spawnCar', function(data, cb)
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
