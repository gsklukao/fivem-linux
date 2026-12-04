-- client/commands.lua — ferramentas de calibração da pista.
--
-- Fluxo recomendado:
--   1. ir ao aeroporto, parar na linha de largada, olhar para o fim da pista
--   2. /pista origem   (grava a posição)
--   3. /pista rumo     (grava o heading)
--   4. /pista testar   (constrói um preview na sua frente)
--   5. /pista salvar   (imprime o bloco para colar em config/tracks.lua)
--
-- /pista tp <id> exige ACE srv1.pista.

local pending = { origin = nil, bearing = nil }

local function notify(text, kind)
    lib.notify({
        title = 'Pista',
        description = text,
        type = kind or 'inform',
        duration = 6000,
    })
end

local function sortedIds()
    local ids = {}
    for id in pairs(Tracks) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

local function showHelp()
    notify('Uso: /pista info | origem | rumo | testar | limpar | construir | salvar | gravar <id> | tp <id>', 'inform')
end

local function showInfo()
    for _, id in ipairs(sortedIds()) do
        local t = Tracks[id]
        notify(('%s | %s | %.2f m | rumo %.1f | calibrada: %s'):format(
            t.label, t.distanceLabel or '?', t.distance, t.bearing,
            t.calibrated and 'sim' or 'NAO'
        ), t.calibrated and 'inform' or 'warning')
        Wait(150)
    end
end

local function captureOrigin()
    local p = GetEntityCoords(PlayerPedId())
    pending.origin = vec3(p.x, p.y, p.z)
    notify(('origem: vec3(%.2f, %.2f, %.2f)'):format(p.x, p.y, p.z))
end

local function captureBearing()
    local heading = GetEntityHeading(PlayerPedId())
    local bearing = (360.0 - heading) % 360.0
    pending.bearing = bearing
    notify(('rumo: %.2f (heading %.2f)'):format(bearing, heading))
end

local function testPreview()
    CreateThread(function()
        local origin = pending.origin or GetEntityCoords(PlayerPedId())
        local bearing = pending.bearing
        if not bearing then
            bearing = (360.0 - GetEntityHeading(PlayerPedId())) % 360.0
        end

        Calibration.previewAt(origin, bearing)
        notify(('preview em %.1f, %.1f | rumo %.1f | 402 m'):format(origin.x, origin.y, bearing))
    end)
end

local function saveBlock()
    local origin = pending.origin or GetEntityCoords(PlayerPedId())
    local bearing = pending.bearing
    if not bearing then
        bearing = (360.0 - GetEntityHeading(PlayerPedId())) % 360.0
    end

    print('--- srv1_arrancada_maps: cole no bloco da pista em config/tracks.lua ---')
    print(('        origin = vec3(%.2f, %.2f, %.2f),'):format(origin.x, origin.y, origin.z))
    print(('        bearing = %.2f,'):format(bearing))
    print('        calibrated = true,')
    print('--------------------------------------------------------------------')

    notify('bloco impresso no console (F8). Para persistir sem editar Lua: /pista gravar <id>', 'success')
end

-- Persiste a calibração no servidor (data/calibration.json) e reconstrói em
-- todos os clientes. É o mesmo caminho do botão "Calibrar aqui" do painel.
local function saveTrack(args)
    local id = args[2]
    local track = id and Tracks[id]

    if not track then
        notify('uso: /pista gravar lsia | sandy', 'error')
        return
    end

    local origin, bearing = pending.origin, pending.bearing
    if not origin then origin, bearing = Calibration.here() end

    local ok, msg = Calibration.calibrateHere(id, origin, bearing)
    notify(ok and msg or (msg or 'falhou'), ok and 'success' or 'error')
end

local function teleport(args)
    local id = args[2]
    local track = id and Tracks[id]

    if not track then
        notify('uso: /pista tp lsia | sandy', 'error')
        return
    end

    local allowed = lib.callback.await('srv1_arrancada_maps:canTeleport', false)
    if not allowed then
        notify('sem permissao (ACE srv1.pista)', 'error')
        return
    end

    local spawn = track.spawn or { d = -3.0, l = 0.0 }
    local p = Geometry.point(track, spawn.d, spawn.l, 0.0)
    local ped = PlayerPedId()

    SetEntityCoords(ped, p.x, p.y, p.z, false, false, false, false)
    SetEntityHeading(ped, Geometry.rotation(track))
    notify(('teleportado para %s'):format(track.label), 'success')
end

RegisterCommand('pista', function(_, args)
    local sub = (args[1] or 'ajuda'):lower()

    if sub == 'ajuda' or sub == 'help' then
        showHelp()
    elseif sub == 'info' then
        showInfo()
    elseif sub == 'origem' then
        captureOrigin()
    elseif sub == 'rumo' then
        captureBearing()
    elseif sub == 'testar' then
        testPreview()
    elseif sub == 'limpar' then
        Builder.clear(true)
        notify('preview removido')
    elseif sub == 'construir' then
        CreateThread(function()
            Builder.clear(true)
            Builder.buildAll()
            notify('pistas reconstruidas')
        end)
    elseif sub == 'salvar' then
        saveBlock()
    elseif sub == 'gravar' then
        saveTrack(args)
    elseif sub == 'tp' then
        teleport(args)
    else
        showHelp()
    end
end, false)

TriggerEvent('chat:addSuggestion', '/pista', 'Ferramentas da pista de arrancada', {
    { name = 'sub', help = 'info | origem | rumo | testar | limpar | construir | salvar | gravar <id> | tp <id>' },
})
