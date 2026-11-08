-- server/state.lua — log de boot, diagnóstico e permissão do teleporte.

lib.callback.register('srv1_arrancada_maps:canTeleport', function(source)
    return IsPlayerAceAllowed(source, 'srv1.pista')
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
