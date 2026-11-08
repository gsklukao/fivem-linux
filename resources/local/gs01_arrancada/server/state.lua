-- server/state.lua — log de boot e diagnostico automatico.

CreateThread(function()
    Wait(3000)

    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    print(('[srv1_arrancada] v%s carregado — modos solo/duel/dupla/test, painel NUI'):format(version))

    for _, id in ipairs(Arrancada.tracks or {}) do
        local ok, track = pcall(function()
            return exports.srv1_arrancada_maps:getTrack(id)
        end)

        if ok and track then
            print(('[srv1_arrancada] pista %s: %.2f m | rumo %.1f | calibrada %s'):format(
                id, tonumber(track.distance) or 0, tonumber(track.bearing) or 0,
                track.calibrated and 'sim' or 'NAO'))
        else
            print(('[srv1_arrancada] pista %s: INDISPONIVEL'):format(id))
        end
    end

    local ok, total = pcall(function()
        return MySQL.scalar.await('SELECT COUNT(*) FROM srv1_drag_events')
    end)
    print(('[srv1_arrancada] eventos no banco: %s'):format(
        ok and tostring(tonumber(total) or 0) or 'erro'))
end)
