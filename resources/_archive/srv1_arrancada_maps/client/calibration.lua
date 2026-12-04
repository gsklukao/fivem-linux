-- client/calibration.lua — calibração persistida + API de mapa para o painel.
--
-- A calibração vive em data/calibration.json (escrita pelo servidor). O cliente
-- pede o arquivo no boot, aplica em Tracks antes de o builder construir e, se
-- alguém calibrar em jogo, o servidor avisa todo mundo para reconstruir.
--
-- O painel da arrancada usa os exports daqui (build/clear/preview/calibrar/tp).

Calibration = { ready = false }

-- Mesmo preview do /pista testar: 402 m com barreiras e cones.
function Calibration.previewTrack(origin, bearing)
    return {
        id = 'preview',
        label = 'Preview',
        origin = origin,
        bearing = bearing,
        distance = 402.34,
        gates = {
            { model = 'prop_barrier_work05', d = 0.0,    l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 0.0,    l = 9.0,  rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 402.34, l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 402.34, l = 9.0,  rot = 90.0, collision = true },
        },
        edges = {
            { model = 'prop_mp_cone_01', from = 6.0, to = 396.0, step = 12.0, l = 7.0, collision = false },
        },
        extras = {},
    }
end

function Calibration.apply(id, origin, bearing)
    local track = Tracks[id]
    if not track then return false end

    track.origin = vec3(origin.x, origin.y, origin.z)
    track.bearing = bearing
    track.calibrated = true
    return true
end

function Calibration.previewAt(origin, bearing)
    CreateThread(function()
        Builder.clear(true)
        Builder.build(Calibration.previewTrack(origin, bearing), { preview = true, silent = true })
    end)
end

function Calibration.here()
    local ped = PlayerPedId()
    local p = GetEntityCoords(ped)
    return vec3(p.x, p.y, p.z), (360.0 - GetEntityHeading(ped)) % 360.0
end

function Calibration.calibrateHere(id, origin, bearing)
    local track = Tracks[id]
    if not track then return false, 'pista desconhecida' end

    if not origin then origin, bearing = Calibration.here() end
    if not bearing then bearing = (360.0 - GetEntityHeading(PlayerPedId())) % 360.0 end

    CreateThread(function()
        local ok, err = lib.callback.await('srv1_arrancada_maps:saveCalibration', false, id, origin, bearing)
        if not ok then
            lib.notify({ title = 'Pista', description = err or 'falhou ao salvar a calibração', type = 'error' })
        end
    end)

    return true, ('salvando %s em %.1f, %.1f, %.1f | rumo %.1f'):format(id, origin.x, origin.y, origin.z, bearing)
end

function Calibration.teleport(id)
    local track = Tracks[id]
    if not track then return false, 'pista desconhecida' end

    local spawn = track.spawn or { d = -3.0, l = 0.0 }
    local p = Geometry.point(track, spawn.d, spawn.l, 0.0)
    local ped = PlayerPedId()

    SetEntityCoords(ped, p.x, p.y, p.z, false, false, false, false)
    SetEntityHeading(ped, Geometry.rotation(track))
    return true
end

-- Boot: aplica o arquivo salvo antes de o builder construir (ver builder.lua).
CreateThread(function()
    local ok, data = pcall(function()
        return lib.callback.await('srv1_arrancada_maps:getCalibration', false)
    end)

    if ok and type(data) == 'table' then
        for id, v in pairs(data) do
            if type(v) == 'table' and v.origin then
                Calibration.apply(id, v.origin, v.bearing)
            end
        end
    end

    Calibration.ready = true
end)

-- Servidor avisou que a calibração mudou: aplica e reconstrói em todo mundo.
RegisterNetEvent('srv1_arrancada_maps:calibrationChanged', function(id, origin, bearing)
    if not Calibration.apply(id, origin, bearing) then return end

    Builder.clear(false)
    Builder.buildAll()
    lib.notify({ title = 'Pista', description = ('calibração de %s aplicada'):format(id), type = 'success' })
end)

-- ---------------------------------------------------------------- exports

exports('previewAt', function(origin, bearing)
    Calibration.previewAt(origin, bearing)
    return true
end)

exports('previewHere', function()
    local origin, bearing = Calibration.here()
    Calibration.previewAt(origin, bearing)
    return { x = origin.x, y = origin.y, z = origin.z, bearing = bearing }
end)

exports('buildAll', function()
    CreateThread(function()
        Builder.clear(false)
        Builder.buildAll()
    end)
    return true
end)

exports('clearProps', function()
    CreateThread(function()
        Builder.clear(false)
        Builder.clear(true)
    end)
    return true
end)

exports('calibrateHere', function(id, origin, bearing)
    return Calibration.calibrateHere(id, origin, bearing)
end)

exports('teleportTo', function(id)
    return Calibration.teleport(id)
end)
