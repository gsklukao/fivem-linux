-- server/quickrace.lua — corrida rapida iniciada pelo jogador (marker + E).
--
-- Diferente do evento de staff: sem inscricao, sem chave e sem aposta.
-- Uma bateria por vez (o Timing e global), tempo medido no servidor e o
-- resultado entra em srv1_drag_records com a classe 'quick'.

QuickRace = { cooldown = {}, pending = {} }

local function notify(src, text, kind, duration)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = duration or 7000,
    })
end

local function playerData(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if not ok or not p or not p.PlayerData then return nil end

    local ci = p.PlayerData.charinfo or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or '')
    name = name:gsub('^%s+', ''):gsub('%s+$', '')
    if name == '' then name = GetPlayerName(src) or 'piloto' end

    return { citizenid = p.PlayerData.citizenid, name = name }
end

---Dados do piloto para o recorde. Exige motorista em veiculo.
local function entryFor(src)
    local p = playerData(src)
    if not p then return nil, 'personagem nao carregado' end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil, 'jogador invalido' end

    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then return nil, 'entre no carro' end
    if GetPedInVehicleSeat(veh, -1) ~= ped then return nil, 'va para o banco do motorista' end

    local model = GetEntityModel(veh)
    local quick = Arrancada.quick or {}
    if quick.vehicles == 'list' then
        local allowed = false
        for _, name in ipairs(quick.vehicleList or {}) do
            if model == GetHashKey(name) then
                allowed = true
                break
            end
        end
        if not allowed then return nil, 'veiculo nao permitido na arrancada' end
    end

    local vehicle = GetDisplayNameFromVehicleModel(model) or 'veiculo'
    local plate = ''
    local ok, value = pcall(function() return exports.qbx_vehicles:GetPlate(veh) end)
    if ok and value then plate = tostring(value) end

    return { citizenid = p.citizenid, name = p.name, vehicle = vehicle, plate = plate }
end

---Copia o que o Timing precisa (nao expor a tabela do config).
local function raceTrack(id)
    local t = Tracks[id]
    if not t then return nil end
    return {
        id = t.id,
        label = t.label,
        shortLabel = t.shortLabel,
        origin = { x = t.origin.x, y = t.origin.y, z = t.origin.z },
        bearing = t.bearing,
        distance = t.distance,
        checkpoints = t.checkpoints,
        lanes = t.lanes,
    }
end

local function nearTrack(src, track)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local pos = GetEntityCoords(ped)
    local o = track.origin
    return #(pos - vec3(o.x, o.y, o.z)) <= (Arrancada.quick.radius or 250.0)
end

local function cooldownLeft(src)
    local untilAt = QuickRace.cooldown[src]
    if not untilAt then return 0 end
    return math.max(0, math.floor((untilAt - GetGameTimer()) / 1000.0 + 0.5))
end

local function laneText(lane)
    if not lane then return 'sem resultado' end
    if lane.foul then return ('QUEIMOU (RT %.3f)'):format(lane.rt or 0.0) end
    if not lane.et then return 'nao completou (DNF)' end
    return ('ET %.3f s | RT %.3f s | %.0f km/h'):format(lane.et, lane.rt or 0.0, lane.trap or 0.0)
end

local function saveRecord(trackId, entry, lane)
    if not entry or not lane or not lane.et or lane.foul or lane.dnf then return end
    DB.addRecord(trackId, 'quick', entry,
        ('%.3f'):format(lane.et),
        lane.trap and ('%.2f'):format(lane.trap) or nil,
        lane.rt and ('%.3f'):format(lane.rt) or nil,
        nil)
end

local function markCooldown(src)
    QuickRace.cooldown[src] = GetGameTimer() + (Arrancada.quick.cooldown or 20) * 1000
end

-- ------------------------------------------------------------------ treino

lib.callback.register('srv1_arrancada:quickSolo', function(src, trackId)
    if not (Arrancada.quick and Arrancada.quick.enabled) then
        return { ok = false, msg = 'corrida rapida desligada' }
    end
    if Timing.isActive() then
        return { ok = false, msg = 'pista ocupada, aguarde a bateria atual' }
    end

    local track = raceTrack(tostring(trackId or ''))
    if not track then return { ok = false, msg = 'pista desconhecida' } end

    local wait = cooldownLeft(src)
    if wait > 0 then return { ok = false, msg = ('aguarde %d s'):format(wait) } end
    if not nearTrack(src, track) then return { ok = false, msg = 'va ate a pista para correr' } end

    local entry, err = entryFor(src)
    if not entry then return { ok = false, msg = err } end

    local started, why = Timing.begin({
        eventId = nil,
        runId = nil,
        track = track,
        laneA = { src = src, entryId = 0, name = entry.name },
        onDone = function(result)
            saveRecord(track.id, entry, result.a)
            local lane = result.a
            local good = lane and lane.et and not lane.foul and not lane.dnf
            notify(src, ('%s | %s'):format(track.shortLabel or track.id, laneText(lane)),
                good and 'success' or 'error', 9000)
            markCooldown(src)
        end,
    })

    if not started then return { ok = false, msg = why or 'nao consegui iniciar' } end

    markCooldown(src)
    return { ok = true, msg = ('largada em %s'):format(track.shortLabel or track.id) }
end)

-- ------------------------------------------------------------------ duelo

lib.callback.register('srv1_arrancada:quickDuel', function(src, targetSrc, trackId)
    if not (Arrancada.quick and Arrancada.quick.enabled) then
        return { ok = false, msg = 'corrida rapida desligada' }
    end
    if Timing.isActive() then return { ok = false, msg = 'pista ocupada, aguarde a bateria atual' } end

    local target = tonumber(targetSrc)
    if not target or target == src then return { ok = false, msg = 'alvo invalido' } end
    if not GetPlayerName(target) then return { ok = false, msg = 'jogador offline' } end

    local track = raceTrack(tostring(trackId or ''))
    if not track then return { ok = false, msg = 'pista desconhecida' } end
    if not nearTrack(src, track) then return { ok = false, msg = 'va ate a pista para correr' } end

    local wait = cooldownLeft(src)
    if wait > 0 then return { ok = false, msg = ('aguarde %d s'):format(wait) } end

    local entry, err = entryFor(src)
    if not entry then return { ok = false, msg = err } end

    QuickRace.pending[target] = {
        from = src,
        fromName = entry.name,
        track = track.id,
        at = GetGameTimer(),
    }

    TriggerClientEvent('srv1_arrancada:duelInvite', target, src, entry.name, track.shortLabel or track.id)
    return { ok = true, msg = 'convite enviado' }
end)

lib.callback.register('srv1_arrancada:duelAnswer', function(src, fromSrc, accept)
    local pending = QuickRace.pending[src]
    QuickRace.pending[src] = nil

    if not pending or pending.from ~= tonumber(fromSrc) then
        return { ok = false, msg = 'convite expirado' }
    end
    if GetGameTimer() - pending.at > 20000 then
        return { ok = false, msg = 'convite expirado' }
    end
    if not accept then
        notify(pending.from, 'desafio recusado', 'error')
        return { ok = true }
    end
    if Timing.isActive() then return { ok = false, msg = 'pista ocupada' } end

    local track = raceTrack(pending.track)
    if not track then return { ok = false, msg = 'pista indisponivel' } end
    if not nearTrack(src, track) or not nearTrack(pending.from, track) then
        return { ok = false, msg = 'os dois precisam estar na pista' }
    end

    local entryA, errA = entryFor(pending.from)
    if not entryA then
        notify(pending.from, errA or 'nao pode correr', 'error')
        return { ok = false, msg = 'desafiante nao pode correr agora' }
    end
    local entryB, errB = entryFor(src)
    if not entryB then return { ok = false, msg = errB or 'nao pode correr' } end

    local started, why = Timing.begin({
        eventId = nil,
        runId = nil,
        track = track,
        laneA = { src = pending.from, entryId = 0, name = entryA.name },
        laneB = { src = src, entryId = 0, name = entryB.name },
        onDone = function(result)
            saveRecord(track.id, entryA, result.a)
            saveRecord(track.id, entryB, result.b)

            notify(pending.from, ('%s | %s | %s'):format(
                track.shortLabel or track.id,
                laneText(result.a),
                result.winner == 'a' and 'VITORIA' or (result.winner == 'b' and 'DERROTA' or 'EMPATE')
            ), result.winner == 'a' and 'success' or 'inform', 9000)

            notify(src, ('%s | %s | %s'):format(
                track.shortLabel or track.id,
                laneText(result.b),
                result.winner == 'b' and 'VITORIA' or (result.winner == 'a' and 'DERROTA' or 'EMPATE')
            ), result.winner == 'b' and 'success' or 'inform', 9000)

            markCooldown(pending.from)
            markCooldown(src)
        end,
    })

    if not started then return { ok = false, msg = why or 'nao consegui iniciar' } end

    markCooldown(pending.from)
    markCooldown(src)
    return { ok = true, msg = 'largada!' }
end)

-- ------------------------------------------------------------------ recordes

lib.callback.register('srv1_arrancada:quickRecords', function(_, trackId)
    return DB.records(tostring(trackId or ''), 'quick', 5) or {}
end)

AddEventHandler('playerDropped', function()
    local src = source
    QuickRace.cooldown[src] = nil
    QuickRace.pending[src] = nil
end)
