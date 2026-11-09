-- server/state.lua — log de boot, diagnóstico e permissão do teleporte.

lib.callback.register('srv1_arrancada_maps:canTeleport', function(source)
    return IsPlayerAceAllowed(source, 'srv1.pista')
end)

-- API server-side para o resource de corrida (o config é local a cada resource).
-- Devolve tabela simples (não vector3) para atravessar o limite entre resources.
exports('getTrack', function(id)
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
            print(('[srv1_arrancada_maps] pista "%s" NAO calibrada (preset aproximado)'):format(track.id))
        end
    end

    print(('[srv1_arrancada_maps] v%s carregado — %d pista(s), %d pendente(s) de calibracao')
        :format(version, total, pendentes))
end)
