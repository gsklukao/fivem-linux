-- server/timing.lua — medição autoritativa da bateria.
-- O servidor agenda o verde, amostra a posição dos pilotos e interpola a saída e a chegada.
-- O cliente só desenha a árvore; não informa tempo nem reação.

Timing = {}
local active = nil

local function nowMs()
    return GetGameTimer()
end

local function project(track, pos)
    local r = math.rad(track.bearing)
    local dx, dy = pos.x - track.origin.x, pos.y - track.origin.y
    return dx * math.sin(r) + dy * math.cos(r)
end

-- Distancia lateral ao eixo da pista (negativo a esquerda da largada).
local function lateral(track, pos)
    local r = math.rad(track.bearing)
    local dx, dy = pos.x - track.origin.x, pos.y - track.origin.y
    return dx * math.cos(r) - dy * math.sin(r)
end

-- Checkpoint so conta quando o piloto passa dentro do raio (d e l).
local function hitCheckpoint(track, lane, cur)
    if lane.cp > #(track.checkpoints or {}) then return end
    local cp = track.checkpoints[lane.cp]
    local radius = cp.radius or 30.0
    if math.abs(cur.along - cp.d) <= radius and math.abs(cur.lat - (cp.l or 0.0)) <= radius then
        lane.cp = lane.cp + 1
    end
end

local function interp(prev, cur, threshold)
    if not prev or prev.along >= threshold or cur.along < threshold then return nil end
    local span = cur.along - prev.along
    if span <= 0.0001 then return cur.t end
    local f = (threshold - prev.along) / span
    return prev.t + (cur.t - prev.t) * f
end

function Timing.isActive()
    return active ~= nil
end

function Timing.begin(opts)
    if active then return false, 'ja existe bateria ativa' end

    local track = opts.track
    if not track then return false, 'pista invalida' end

    local function makeLane(data)
        if not data then return nil end
        return {
            src = data.src,
            entryId = data.entryId,
            name = data.name,
            last = nil,
            leftAt = nil,
            finishAt = nil,
            trap = nil,
            dnf = false,
            cp = 1,
            ready = true,
            trace = {},
        }
    end

    local laneA = makeLane(opts.laneA)
    local laneB = makeLane(opts.laneB)

    if (not laneA or not laneA.src) and (not laneB or not laneB.src) then
        return false, 'sem piloto online'
    end

    local startAt = nowMs()
    local greenAt = startAt + Arrancada.greenDelay()

    active = {
        eventId = opts.eventId,
        runId = opts.runId,
        track = track,
        laneA = laneA,
        laneB = laneB,
        startAt = startAt,
        greenAt = greenAt,
        onDone = opts.onDone,
    }

    -- Coloca cada piloto na faixa real da pista antes da arvore. A amostragem
    -- fica esperando o ack do cliente (placed) por ate 3 s, para o teleporte
    -- nao virar "queima de largada" por latencia.
    for key, lane in pairs({ a = laneA, b = laneB }) do
        if lane and lane.src then
            if track.lanes then
                lane.ready = false
                lane.readyDeadline = startAt + 3000
                TriggerClientEvent('srv1_arrancada:place', lane.src, track.id, key)
            end
            TriggerClientEvent('srv1_arrancada:tree', lane.src, math.max(0, greenAt - nowMs()))
        end
    end

    CreateThread(function()
        Timing.loop()
    end)

    return true
end

function Timing.sample(a, lane, cur)
    local speed = 0.0
    if lane.last then
        local dt = (cur.t - lane.last.t) / 1000.0
        if dt > 0 then
            speed = ((cur.along - lane.last.along) / dt) * 3.6
        end
    end
    cur.v = speed

    if #lane.trace < 3000 then
        lane.trace[#lane.trace + 1] = {
            t = math.floor(cur.t - a.greenAt),
            d = math.floor(cur.along * 10.0 + 0.5) / 10.0,
            v = math.floor(speed + 0.5),
        }
    end

    if not lane.leftAt then
        if lane.last then
            local cross = interp(lane.last, cur, Arrancada.timing.startLine)
            if cross then lane.leftAt = cross end
        end
        if not lane.leftAt and cur.along >= Arrancada.timing.startLine then
            lane.leftAt = cur.t
        end
    end

    if a.track and a.track.checkpoints and #a.track.checkpoints > 0 then
        hitCheckpoint(a.track, lane, cur)
    end

    local cpsDone = not (a.track.checkpoints and #a.track.checkpoints > 0) or lane.cp > #a.track.checkpoints

    if cpsDone and not lane.finishAt and cur.along >= a.track.distance then
        if lane.last then
            lane.finishAt = interp(lane.last, cur, a.track.distance) or cur.t
            local dt = (cur.t - lane.last.t) / 1000.0
            if dt > 0 then
                lane.trap = ((cur.along - lane.last.along) / dt) * 3.6
            end
        else
            lane.finishAt = cur.t
        end
    end

    lane.last = cur
end

local function laneDone(lane)
    if not lane then return true end
    if lane.dnf then return true end
    return lane.finishAt ~= nil
end

function Timing.done(a)
    return laneDone(a.laneA) and laneDone(a.laneB)
end

function Timing.winner(r)
    local a, b = r.a, r.b
    if not a and not b then return nil end
    if not a then return 'b' end
    if not b then return 'a' end

    if a.foul and not b.foul then return 'b' end
    if b.foul and not a.foul then return 'a' end

    if a.foul and b.foul then
        if not a.leftAt or not b.leftAt then return nil end
        -- quem saiu antes queimou primeiro e perde
        return a.leftAt < b.leftAt and 'b' or 'a'
    end

    if a.dnf and not b.dnf then return 'b' end
    if b.dnf and not a.dnf then return 'a' end
    if a.dnf and b.dnf then return nil end

    if not a.finishAt or not b.finishAt then return nil end
    if math.abs(a.finishAt - b.finishAt) < 1 then return nil end

    return a.finishAt < b.finishAt and 'a' or 'b'
end

function Timing.loop()
    local a = active
    if not a then return end

    local deadline = a.greenAt + (Arrancada.timing.maxRun * 1000)

    while active == a and nowMs() <= deadline do
        local t = nowMs()

        for _, lane in pairs({ a.laneA, a.laneB }) do
            if lane and lane.src and not lane.dnf then
                if not lane.ready and t >= (lane.readyDeadline or 0) then
                    lane.ready = true
                end

                local ped = GetPlayerPed(lane.src)
                if ped ~= 0 then
                    if lane.ready then
                        local pos = GetEntityCoords(ped)
                        local cur = {
                            t = t,
                            along = project(a.track, pos),
                            lat = lateral(a.track, pos),
                        }
                        Timing.sample(a, lane, cur)
                    end
                else
                    lane.dnf = true
                end
            end
        end

        if Timing.done(a) then break end
        Wait(Arrancada.timing.poll)
    end

    Timing.finish()
end

function Timing.finish()
    local a = active
    if not a then return end
    active = nil

    local function laneResult(lane)
        if not lane then return nil end
        local rt = lane.leftAt and ((lane.leftAt - a.greenAt) / 1000.0) or nil
        local et = (lane.leftAt and lane.finishAt) and ((lane.finishAt - lane.leftAt) / 1000.0) or nil

        return {
            entryId = lane.entryId,
            name = lane.name,
            rt = rt,
            et = et,
            trap = lane.trap,
            foul = rt ~= nil and rt < -0.005,
            dnf = lane.dnf or lane.finishAt == nil,
            finishAt = lane.finishAt,
            leftAt = lane.leftAt,
            checkpoints = (lane.cp or 1) - 1,
        }
    end

    local result = {
        eventId = a.eventId,
        runId = a.runId,
        status = 'finished',
        a = laneResult(a.laneA),
        b = laneResult(a.laneB),
        traces = {
            a = a.laneA and a.laneA.trace or nil,
            b = a.laneB and a.laneB.trace or nil,
        },
    }
    result.winner = Timing.winner(result)

    if a.onDone then
        local ok, err = pcall(a.onDone, result)
        if not ok then
            print(('[srv1_arrancada] erro no onDone: %s'):format(err))
        end
    end
end

function Timing.cancel()
    local a = active
    if not a then return end
    active = nil

    for _, lane in pairs({ a.laneA, a.laneB }) do
        if lane and lane.src then
            TriggerClientEvent('srv1_arrancada:treeAbort', lane.src)
        end
    end

    if a.onDone then
        pcall(a.onDone, {
            eventId = a.eventId,
            runId = a.runId,
            status = 'aborted',
            a = nil,
            b = nil,
            winner = nil,
        })
    end
end

-- Ack do cliente depois do teleporte de largada: libera a amostragem da faixa.
RegisterNetEvent('srv1_arrancada:placed', function(trackId, laneKey)
    local src = source
    local a = active
    if not a or not a.track or a.track.id ~= trackId then return end

    for key, lane in pairs({ a = a.laneA, b = a.laneB }) do
        if lane and lane.src == src and key == laneKey then
            lane.ready = true
            lane.last = nil
            return
        end
    end
end)
