-- client/quickrace.lua — corrida rapida: markers de treino/disputa/registro
-- e as linhas de largada/chegada no chao.
--
-- Os pontos vem do servidor (data/points.json, editavel no painel) e caem
-- para o config da pista quando ainda nao ha nada salvo.

local STYLE = {
    treino = {
        label = '[E] Corrida de treino',
        color = { 0, 255, 120, 120 },
        scale = 1.6,
        requireVehicle = true,
    },
    disputa = {
        label = '[E] Desafiar alguem',
        color = { 255, 60, 60, 120 },
        scale = 1.6,
        requireVehicle = true,
    },
    registro = {
        label = '[E] Recordes da pista',
        color = { 255, 200, 0, 120 },
        scale = 1.4,
        requireVehicle = false,
    },
}

local function notify(text, kind)
    lib.notify({
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = 7000,
    })
end

local function nearestPlayer(maxDist)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local best, bestDist = nil, maxDist or 15.0

    for _, player in ipairs(GetActivePlayers()) do
        if player ~= PlayerId() then
            local other = GetPlayerPed(player)
            if other ~= 0 and not IsEntityDead(other) then
                local dist = #(pos - GetEntityCoords(other))
                if dist < bestDist then
                    best, bestDist = player, dist
                end
            end
        end
    end

    return best and GetPlayerServerId(best) or nil
end

local function showRecords(trackId)
    local ok, rows = pcall(function()
        return lib.callback.await('srv1_arrancada:quickRecords', false, trackId)
    end)

    if not ok or type(rows) ~= 'table' or #rows == 0 then
        notify('Sem recorde nesta pista ainda.', 'inform')
        return
    end

    local lines = {}
    for i, row in ipairs(rows) do
        lines[#lines + 1] = ('%d. %s — %.3f s (%s km/h)'):format(
            i, row.name or '?', tonumber(row.et) or 0.0,
            ('%.0f'):format(tonumber(row.trap) or 0.0)
        )
    end

    lib.alertDialog({
        header = ('Recordes — %s'):format(trackId),
        content = table.concat(lines, '\n'),
        centered = true,
        cancel = true,
    })
end

local function act(kind, trackId)
    if kind == 'registro' then
        showRecords(trackId)
        return
    end

    if kind == 'disputa' then
        local target = nearestPlayer(Arrancada.quick and Arrancada.quick.maxDuelDistance or 15.0)
        if not target then
            notify('Ninguem por perto para desafiar.', 'error')
            return
        end

        local ok, res = pcall(function()
            return lib.callback.await('srv1_arrancada:quickDuel', false, target, trackId)
        end)
        notify(ok and res and res.msg or 'falhou', (ok and res and res.ok) and 'success' or 'error')
        return
    end

    local ok, res = pcall(function()
        return lib.callback.await('srv1_arrancada:quickSolo', false, trackId)
    end)
    notify(ok and res and res.msg or 'falhou', (ok and res and res.ok) and 'success' or 'error')
end

local function addMarker(trackId, item, index)
    local track = Tracks[trackId]
    if not track then return end

    local pos
    if item.x then
        pos = vec3(item.x, item.y, item.z)
    else
        pos = Geometry.point(track, item.d or 0.0, item.l or 0.0, 0.0)
    end

    local style = STYLE[item.kind] or STYLE.treino
    local id = ('quick:%s:%s:%d'):format(trackId, tostring(item.kind), index)

    MarkerInteract.add(id, {
        pos = pos,
        radius = 3.0,
        marker = { type = 1, scale = style.scale, color = style.color },
        label = style.label,
        requireVehicle = style.requireVehicle,
        vehicleLabel = '[E] entre em um veiculo para correr',
        onSelect = function()
            act(item.kind, trackId)
        end,
    })
end

local function buildAll(fromServer)
    MarkerInteract.clear()

    local seen = {}
    if type(fromServer) == 'table' then
        for trackId, list in pairs(fromServer) do
            seen[trackId] = true
            for index, item in ipairs(list or {}) do
                addMarker(trackId, item, index)
            end
        end
    end

    -- Pista sem nada salvo ainda: usa o config como semente.
    for trackId, track in pairs(Tracks) do
        if not seen[trackId] and track.interactions then
            for index, item in ipairs(track.interactions) do
                addMarker(trackId, item, index)
            end
        end
    end
end

CreateThread(function()
    Wait(1500)
    local ok, data = pcall(function()
        return lib.callback.await('srv1_arrancada:interactions', false)
    end)
    buildAll(ok and data or nil)
end)

RegisterNetEvent('srv1_arrancada:interactions', function(data)
    buildAll(type(data) == 'table' and data or nil)
end)

RegisterNetEvent('srv1_arrancada:duelInvite', function(fromSrc, fromName, trackLabel)
    CreateThread(function()
        local res = lib.alertDialog({
            header = 'Desafio de arrancada',
            content = ('%s te desafiou em %s.\nAceitar?'):format(fromName or '?', trackLabel or '?'),
            centered = true,
            cancel = true,
        })

        local ok, out = pcall(function()
            return lib.callback.await('srv1_arrancada:duelAnswer', false, fromSrc, res == 'confirm')
        end)

        if ok and out and out.msg then
            notify(out.msg, out.ok and 'success' or 'error')
        end
    end)
end)

-- ------------------------------------------------------- linhas no chao

local function drawStrip(track, d, l1, l2, r, g, b)
    local a = Geometry.point(track, d, l1, 0.05)
    local p2 = Geometry.point(track, d, l2, 0.05)
    if not a or not p2 then return end

    DrawLine(a.x, a.y, a.z, p2.x, p2.y, p2.z, r, g, b, 200)

    local steps = math.max(2, math.floor(math.abs(l2 - l1) / 1.5))
    for i = 0, steps do
        local l = l1 + (l2 - l1) * (i / steps)
        local p = Geometry.point(track, d, l, 0.05)
        if p then
            DrawMarker(1, p.x, p.y, p.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                0.55, 0.55, 0.2, r, g, b, 170, false, false, 2, false, nil, nil, false)
        end
    end
end

CreateThread(function()
    while true do
        local sleep = 1000
        local pos = GetEntityCoords(PlayerPedId())

        for _, track in pairs(Tracks) do
            local origin = Geometry.point(track, 0.0, 0.0, 0.0)
            if origin and #(pos - origin) < 500.0 then
                sleep = 0

                if track.lanes then
                    local a = track.lanes.a or { l = 0.0 }
                    local b = track.lanes.b or { l = 0.0 }
                    drawStrip(track, 0.0, a.l or 0.0, b.l or 0.0, 0, 255, 120)
                end

                if track.finishLine then
                    drawStrip(track, track.distance,
                        track.finishLine.l1 or 0.0, track.finishLine.l2 or 0.0, 255, 60, 60)
                end
            end
        end

        Wait(sleep)
    end
end)
