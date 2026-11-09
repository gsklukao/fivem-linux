-- server/state.lua — log de boot, diagnóstico, permissão do teleporte e
-- persistência da calibração (data/calibration.json).

local CALIBRATION_FILE = 'data/calibration.json'

local calibration = {}

local function applyCalibration(id, origin, bearing)
    local t = Tracks[id]
    if not t then return false end

    t.origin = vec3(origin.x, origin.y, origin.z)
    t.bearing = bearing
    t.calibrated = true
    return true
end

local function loadCalibration()
    local raw = LoadResourceFile(GetCurrentResourceName(), CALIBRATION_FILE)
    if not raw or raw == '' then return end

    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then
        print('[srv1_arrancada] calibration.json invalido (ignorado)')
        return
    end

    for id, v in pairs(data) do
        if type(v) == 'table' and v.origin and v.bearing then
            if applyCalibration(id, v.origin, v.bearing) then
                calibration[id] = v
            end
        end
    end
end

loadCalibration()

lib.callback.register('srv1_arrancada:getCalibration', function()
    return calibration
end)

---Grava a calibracao de uma pista (usado pelo editor do painel e pelo /pista).
---@return boolean ok, string? msg
function SaveTrackCalibration(id, origin, bearing, src)
    if type(id) ~= 'string' or type(origin) ~= 'table' then
        return false, 'dados invalidos'
    end

    local x, y, z = tonumber(origin.x), tonumber(origin.y), tonumber(origin.z)
    bearing = tonumber(bearing)
    if not x or not y or not z or not bearing then
        return false, 'dados invalidos'
    end

    -- Sanidade: coordenadas fora do mundo sao recusadas (nunca confiar na NUI).
    if math.abs(x) > 12000.0 or math.abs(y) > 12000.0 or z < -200.0 or z > 4000.0 then
        return false, 'coordenadas fora do mapa'
    end
    bearing = bearing % 360.0

    if not applyCalibration(id, { x = x, y = y, z = z }, bearing) then
        return false, 'pista desconhecida'
    end

    calibration[id] = { origin = { x = x, y = y, z = z }, bearing = bearing }
    SaveResourceFile(GetCurrentResourceName(), CALIBRATION_FILE, json.encode(calibration, { indent = true }), -1)

    if src then
        TriggerClientEvent('srv1_arrancada:calibrationChanged', src, id, calibration[id].origin, bearing)
    else
        TriggerClientEvent('srv1_arrancada:calibrationChanged', -1, id, calibration[id].origin, bearing)
    end

    print(('[srv1_arrancada] calibracao salva: %s | origem %.2f, %.2f, %.2f | rumo %.2f')
        :format(id, x, y, z, bearing))

    return true
end

lib.callback.register('srv1_arrancada:saveCalibration', function(source, id, origin, bearing)
    if not IsPlayerAceAllowed(source, 'srv1.pista') and not IsPlayerAceAllowed(source, 'srv1.arrancada') then
        return false, 'sem permissao (ACE srv1.pista)'
    end
    return SaveTrackCalibration(id, origin, bearing)
end)

lib.callback.register('srv1_arrancada:canTeleport', function(source)
    return IsPlayerAceAllowed(source, 'srv1.pista')
end)

-- API server-side para o resource de corrida (o config é local a cada resource).
-- Devolve tabela simples (não vector3) para atravessar o limite entre resources.
-- API interna (mesmo resource). Devolve tabela simples para atravessar o
-- limite de funcoes/eventos sem depender de export de outro resource.
function trackInfo(id)
    local t = Tracks[id]
    if not t then return nil end

    return {
        id = t.id,
        label = t.label,
        origin = { x = t.origin.x, y = t.origin.y, z = t.origin.z },
        bearing = t.bearing,
        distance = t.distance,
        shutdown = t.shutdown,
        laneOffset = t.laneOffset,
        calibrated = t.calibrated,
    }
end

exports('getTrack', function(id)
    return trackInfo(id)
end)

exports('getPoint', function(id, d, l, dz)
    local p = Geometry.trackPoint(id, d, l, dz)
    if not p then return nil end
    return { x = p.x, y = p.y, z = p.z }
end)

CreateThread(function()
    Wait(1000)

    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    local total, pendentes = 0, 0

    for _, track in pairs(Tracks or {}) do
        total = total + 1
        if not track.calibrated then
            pendentes = pendentes + 1
            print(('[srv1_arrancada] pista "%s" NAO calibrada (preset aproximado)'):format(track.id))
        end
    end

    print(('[srv1_arrancada] v%s carregado — %d pista(s), %d pendente(s) de calibracao')
        :format(version, total, pendentes))
end)
