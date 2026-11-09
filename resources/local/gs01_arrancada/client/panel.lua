-- client/panel.lua — abre/fecha a NUI do painel e faz a ponte com o servidor.

local isOpen = false

function isArrancadaPanelOpen()
    return isOpen
end

-- O editor de mapa fecha o painel para colocar props no mundo. O estado
-- (isOpen) continua: depois do placement o painel volta sozinho.
function hideArrancadaPanel()
    if not isOpen then return end
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'minimize' })
end

function restoreArrancadaPanel()
    if not isOpen then return end
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'restore' })
end

local function setOpen(value)
    isOpen = value
    SetNuiFocus(value, value)
    SendNUIMessage({ type = value and 'open' or 'close' })
end

RegisterNetEvent('srv1_arrancada:panel', function()
    if not isOpen then setOpen(true) end
end)

RegisterNUICallback('close', function(_, cb)
    if type(closeRacewarsPanel) == 'function' then closeRacewarsPanel() end
    setOpen(false)
    cb({ ok = true })
end)

-- Aba "Mapa do evento": reaproveita o editor de pista/props do RaceWars,
-- agora dentro do mesmo painel e do mesmo ACE.
RegisterNUICallback('racewarsOpen', function(_, cb)
    local ok = false
    if type(openRacewarsPanel) == 'function' then ok = openRacewarsPanel() == true end
    cb({ ok = ok })
end)

RegisterNUICallback('racewarsClose', function(_, cb)
    if type(closeRacewarsPanel) == 'function' then closeRacewarsPanel() end
    if isOpen then SetNuiFocus(true, true) end
    cb({ ok = true })
end)

RegisterNUICallback('load', function(_, cb)
    local data = lib.callback.await('srv1_arrancada:panel', false)
    cb(data or { ok = false })
end)

RegisterNUICallback('analysis', function(data, cb)
    local res = lib.callback.await('srv1_arrancada:analysis', false, data and data.runId or nil)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('action', function(data, cb)
    local name = data and data.name
    local args = data and data.args or {}

    local res = lib.callback.await('srv1_arrancada:panelAction', false, name, args)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

-- Aba "Mapa" do painel: constrói/limpa props, preview, calibra e teleporta.
-- Quem chama é a NUI do painel, que só abre para staff (srv1.arrancada).
RegisterNUICallback('mapAction', function(data, cb)
    local name = data and data.name
    local track = data and data.track

    local ok, res, msg = pcall(function()
        if name == 'build' then
            CreateThread(function()
                Builder.clear(false)
                Builder.buildAll()
            end)
            return true, 'construindo pistas'
        elseif name == 'clear' then
            Builder.clear(false)
            Builder.clear(true)
            return true, 'props limpos'
        elseif name == 'preview' then
            local origin, bearing = Calibration.here()
            Calibration.previewAt(origin, bearing)
            return true, ('preview em %.1f, %.1f | rumo %.1f'):format(origin.x, origin.y, bearing)
        elseif name == 'calibrate' then
            return Calibration.calibrateHere(track)
        elseif name == 'teleport' then
            return Calibration.teleport(track)
        end

        return false, 'acao desconhecida'
    end)

    if not ok then
        cb({ ok = false, msg = tostring(res) })
        return
    end

    cb({ ok = res ~= false, msg = msg })
end)

-- ---------------------------------------------------------------- NPCs

local function groundHere()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local x, y, z = coords.x, coords.y, coords.z

    local found, gz = GetGroundZFor_3dCoord(x, y, z + 2.5, false)
    if found and gz and gz > -100.0 and math.abs(gz - z) < 50.0 then
        z = gz + 0.05
    end

    return x, y, z, GetEntityHeading(ped)
end

RegisterNUICallback('npcAdd', function(data, cb)
    local x, y, z, heading = groundHere()
    local res = lib.callback.await('srv1_arrancada:npcAction', false, 'add', {
        model = data and data.model,
        label = data and data.label,
        role = data and data.role,
        x = x, y = y, z = z, heading = heading,
    })
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('npcEdit', function(data, cb)
    local res = lib.callback.await('srv1_arrancada:npcAction', false, 'update', {
        id = data and data.id,
        model = data and data.model,
        label = data and data.label,
        role = data and data.role,
    })
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('npcMove', function(data, cb)
    local x, y, z, heading = groundHere()
    local res = lib.callback.await('srv1_arrancada:npcAction', false, 'update', {
        id = data and data.id,
        x = x, y = y, z = z, heading = heading,
    })
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('npcTeleport', function(data, cb)
    local x, y, z = tonumber(data and data.x), tonumber(data and data.y), tonumber(data and data.z)
    if not x or not y or not z then
        cb({ ok = false, msg = 'coordenadas invalidas' })
        return
    end
    local ped = PlayerPedId()
    local entity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped
    SetEntityCoordsNoOffset(entity, x, y, z + 0.5, false, false, false)
    cb({ ok = true })
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocus(false, false) end
end)
