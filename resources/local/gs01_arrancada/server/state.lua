-- server/state.lua — log de boot do núcleo.

CreateThread(function()
    Wait(1500)

    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    print(('[srv1_arrancada] v%s carregado — modos solo/duel/dupla/test, painel NUI'):format(version))
end)
