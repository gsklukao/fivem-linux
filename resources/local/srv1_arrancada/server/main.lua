-- server/main.lua — ciclo do evento, comandos de staff, callbacks do painel/menu.

math.randomseed(os.time())

local active = nil
local activeSeries = nil
local lastTest = nil   -- ultimo teste de pista (nao grava no banco)
local onRunDone

-- ---------------------------------------------------------------- utilidades

local function reply(src, text, kind)
    if src == 0 then
        print(('[srv1_arrancada] %s'):format(text))
    else
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Arrancada',
            description = text,
            type = kind or 'inform',
            duration = 7000,
        })
    end
end

local function notify(src, text, kind, duration)
    if src == 0 then
        print(('[srv1_arrancada] %s'):format(text))
        return
    end
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = duration or 7000,
    })
end

local function isStaff(src)
    return src == 0 or IsPlayerAceAllowed(src, Arrancada.permissions.staff)
end

local function playerData(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if not ok or not p or not p.PlayerData then return nil end

    local ci = p.PlayerData.charinfo or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or '')
    name = name:gsub('^%s+', ''):gsub('%s+$', '')
    if name == '' then name = GetPlayerName(src) or 'piloto' end

    return {
        citizenid = p.PlayerData.citizenid,
        name = name,
    }
end

local function srcForCitizen(citizenid)
    for _, raw in ipairs(GetPlayers()) do
        local src = tonumber(raw)
        local p = playerData(src)
        if p and p.citizenid == citizenid then return src end
    end
    return nil
end

local function entryList(ev)
    local list = {}
    for _, e in pairs(ev.entries) do list[#list + 1] = e end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function roundRuns(ev, round)
    local list = {}
    for _, r in pairs(ev.runs) do
        if tonumber(r.round_no) == round then list[#list + 1] = r end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function currentRun(ev)
    local list = {}
    for _, r in pairs(ev.runs) do
        if r.status == 'scheduled' then list[#list + 1] = r end
    end
    if #list == 0 then return nil end
    table.sort(list, function(a, b)
        local ra, rb = tonumber(a.round_no), tonumber(b.round_no)
        if ra == rb then return a.id < b.id end
        return ra < rb
    end)
    return list[1]
end

local function notifyEntry(ev, entry, text, kind)
    if not entry then return end
    local src = srcForCitizen(entry.citizenid)
    if src then reply(src, text, kind) end
end

local function fmt3(x)
    if not x then return nil end
    return tonumber(('%0.3f'):format(x))
end

local function fmt2(x)
    if not x then return nil end
    return tonumber(('%0.2f'):format(x))
end

local function laneText(label, lane)
    if not lane then return '' end
    if lane.foul then
        return ('%s: QUEIMOU (RT %.3f)'):format(label, lane.rt or 0)
    end
    if not lane.et then
        return ('%s: sem tempo (DNF)'):format(label)
    end
    return ('%s: ET %.3fs | RT %.3fs | %.0f km/h'):format(label, lane.et, lane.rt or 0, lane.trap or 0)
end

-- ---------------------------------------------------------------- evento

local function loadEvent(id)
    local row = DB.getEvent(id)
    if not row then return nil end

    local ev = {
        id = tonumber(row.id),
        track = row.track,
        mode = row.mode,
        class = row.class,
        status = row.status,
        seriesId = row.series_id and tonumber(row.series_id) or nil,
        stageNo = tonumber(row.stage_no) or 0,
        entryFee = tonumber(row.entry_fee) or 0,
        prizePool = tonumber(row.prize_pool) or 0,
        prizePaid = tonumber(row.prize_paid) == 1,
        entries = {},
        byCitizen = {},
        runs = {},
        round = 1,
    }

    for _, e in ipairs(DB.getEntries(ev.id) or {}) do
        e.id = tonumber(e.id)
        ev.entries[e.id] = e
        ev.byCitizen[e.citizenid] = e
    end

    for _, r in ipairs(DB.getRuns(ev.id) or {}) do
        r.id = tonumber(r.id)
        r.round_no = tonumber(r.round_no)
        r.bracket = r.bracket or 'wb'
        ev.runs[r.id] = r
        if r.round_no > ev.round then ev.round = r.round_no end
    end

    return ev
end

local function payTo(citizenid, amount, reason, name, place, eventId)
    if amount <= 0 then return end

    local status = 'claim'
    local player = exports.qbx_core:GetPlayerByCitizenId(citizenid)
    if player then
        player.Functions.AddMoney('bank', amount, reason)
        status = 'paid'
    end

    DB.addPrize(eventId, citizenid, name or 'piloto', place or 1, amount, status)
end

-- Campeao e vice do evento (bracket: vencedor da ultima bateria; solo: melhor ET).
local function podium(ev)
    local best = {}
    for _, r in pairs(ev.runs) do
        if r.status == 'finished' then
            if r.entry_a then
                local et = tonumber(r.et_a)
                if et then best[#best + 1] = { entry = ev.entries[tonumber(r.entry_a)], et = et } end
            end
            if r.entry_b then
                local et = tonumber(r.et_b)
                if et then best[#best + 1] = { entry = ev.entries[tonumber(r.entry_b)], et = et } end
            end
        end
    end

    if #best == 0 then return nil, nil end
    table.sort(best, function(a, b) return a.et < b.et end)

    if ev.mode == 'duel' or ev.mode == 'dupla' then
        local final, finalRound = nil, -1
        for _, r in pairs(ev.runs) do
            if r.status == 'finished' and tonumber(r.round_no or 0) >= finalRound
                and tonumber(r.winner) then
                final, finalRound = r, tonumber(r.round_no or 0)
            end
        end
        if not final then return best[1].entry, best[2] and best[2].entry end

        local champ = ev.entries[tonumber(final.winner)]
        local otherId = tonumber(final.winner) == tonumber(final.entry_a)
            and final.entry_b or final.entry_a
        return champ, otherId and ev.entries[tonumber(otherId)] or nil
    end

    return best[1].entry, best[2] and best[2].entry
end

local function payPrize(ev)
    if ev.prizePaid or (tonumber(ev.prizePool) or 0) <= 0 then return end
    if ev.mode == 'test' then return end

    local champion, runner = podium(ev)
    if not champion then
        print(('[srv1_arrancada] evento %d encerrado sem resultado; premio nao pago'):format(ev.id))
        return
    end

    local pool = math.floor(ev.prizePool)
    local first = runner and math.floor(pool * 0.70) or pool
    local second = pool - first

    payTo(champion.citizenid, first, 'arrancada-premio', champion.name, 1, ev.id)
    if runner and second > 0 then
        payTo(runner.citizenid, second, 'arrancada-premio', runner.name, 2, ev.id)
    end

    ev.prizePaid = true
    DB.markPrizePaid(ev.id)
    print(('[srv1_arrancada] premio do evento %d: R$ %d / R$ %d')
        :format(ev.id, first, runner and second or 0))
end

local function finishEvent(ev)
    if ev.status == 'finished' then return end
    ev.status = 'finished'
    DB.setEventStatus(ev.id, 'finished')
    payPrize(ev)
    print(('[srv1_arrancada] evento %d encerrado (%s/%s)'):format(ev.id, ev.track, ev.mode))
end

local function resolveByes(ev)
    for _, r in ipairs(roundRuns(ev, ev.round)) do
        if r.status == 'scheduled' and not r.entry_b then
            r.status = 'finished'
            r.winner = r.entry_a
            DB.finishRun(r.id, { winner = r.entry_a, status = 'finished' })
        end
    end
end

local function nextRound(ev)
    local runs = roundRuns(ev, ev.round)
    if #runs == 0 then return end
    for _, r in ipairs(runs) do
        if r.status ~= 'finished' then return end
    end

    local winners = {}
    for _, r in ipairs(runs) do
        local wid = r.winner and tonumber(r.winner)
        if wid and ev.entries[wid] then winners[#winners + 1] = ev.entries[wid] end
    end

    if #winners <= 1 then
        finishEvent(ev)
        return
    end

    ev.round = ev.round + 1
    for _, p in ipairs(Bracket.pair(winners)) do
        local id = DB.createRun(ev.id, ev.round, p.a.id, p.b and p.b.id or nil)
        if id then
            ev.runs[tonumber(id)] = {
                id = tonumber(id),
                event_id = ev.id,
                round_no = ev.round,
                entry_a = p.a.id,
                entry_b = p.b and p.b.id or nil,
                status = 'scheduled',
            }
        end
    end

    resolveByes(ev)
    nextRound(ev)
end

local function settleWager(ev, run, result)
    local wager = DB.wagerForRun(run.id)
    if not wager then return end

    if wager.status ~= 'ready' then
        DB.markWager(run.id, 'canceled', nil)
        return
    end

    local winnerEntry = nil
    if result.winner == 'a' then
        winnerEntry = ev.entries[tonumber(run.entry_a)]
    elseif result.winner == 'b' then
        winnerEntry = ev.entries[tonumber(run.entry_b)]
    end

    local loserPlate = result.winner == 'a' and wager.plate_b or wager.plate_a

    if not winnerEntry or not loserPlate then
        DB.markWager(run.id, 'canceled', nil)
        return
    end

    local ok, transferred, msg = pcall(function()
        return exports.srv1_oficina:transferCar(loserPlate, winnerEntry.citizenid, 'wager')
    end)

    if ok and transferred then
        DB.markWager(run.id, 'settled', loserPlate)
        notifyEntry(ev, winnerEntry,
            ('Aposta de carro: voce levou a placa %s.'):format(loserPlate), 'success')

        local loserEntry = winnerEntry == ev.entries[tonumber(run.entry_a)]
            and ev.entries[tonumber(run.entry_b)]
            or ev.entries[tonumber(run.entry_a)]

        notifyEntry(ev, loserEntry,
            ('Aposta de carro: a placa %s agora e do vencedor.'):format(loserPlate), 'error')
    else
        DB.markWager(run.id, 'failed', nil)
        notifyEntry(ev, winnerEntry,
            ('Aposta de carro falhou: %s'):format(tostring(msg or 'erro')), 'error')
    end
end

onRunDone = function(ev, run, result)
    if result.status == 'aborted' then
        run.status = 'scheduled'
        DB.resetRun(run.id)
        Bets.refund(run.id)

        local wager = DB.wagerForRun(run.id)
        if wager then DB.markWager(run.id, 'canceled', nil) end
        if run.entry_a then
            notifyEntry(ev, ev.entries[tonumber(run.entry_a)], 'Bateria cancelada; pode ser chamada de novo.', 'warning')
        end
        if run.entry_b then
            notifyEntry(ev, ev.entries[tonumber(run.entry_b)], 'Bateria cancelada; pode ser chamada de novo.', 'warning')
        end
        return
    end

    local entryA = run.entry_a and ev.entries[tonumber(run.entry_a)] or nil
    local entryB = run.entry_b and ev.entries[tonumber(run.entry_b)] or nil

    local winnerId = nil
    if result.winner == 'a' and entryA then winnerId = entryA.id end
    if result.winner == 'b' and entryB then winnerId = entryB.id end

    run.status = 'finished'
    run.winner = winnerId
    run.et_a = fmt3(result.a and result.a.et)
    run.et_b = fmt3(result.b and result.b.et)
    run.rt_a = fmt3(result.a and result.a.rt)
    run.rt_b = fmt3(result.b and result.b.rt)
    run.trap_a = fmt2(result.a and result.a.trap)
    run.trap_b = fmt2(result.b and result.b.trap)

    DB.finishRun(run.id, {
        winner = winnerId,
        etA = run.et_a,
        etB = run.et_b,
        rtA = run.rt_a,
        rtB = run.rt_b,
        trapA = run.trap_a,
        trapB = run.trap_b,
        status = 'finished',
    })

    if result.traces then
        if result.traces.a and #result.traces.a > 1 then
            DB.saveTrace(run.id, ev.id, run.entry_a, 'a', result.traces.a)
        end
        if result.traces.b and #result.traces.b > 1 then
            DB.saveTrace(run.id, ev.id, run.entry_b, 'b', result.traces.b)
        end
    end

    settleWager(ev, run, result)

    if result.winner then
        Bets.settle(run.id, result.winner)
    else
        Bets.refund(run.id)
    end

    local pointsOn = Arrancada.modes[ev.mode] and Arrancada.modes[ev.mode].points

    if pointsOn then
        if entryA then DB.addPoints(ev.id, entryA.citizenid, Arrancada.points.participation, 'participacao') end
        if entryB then DB.addPoints(ev.id, entryB.citizenid, Arrancada.points.participation, 'participacao') end

        if (ev.mode == 'duel' or ev.mode == 'dupla') and winnerId then
            local winner = ev.entries[winnerId]
            local loser = winnerId == (entryA and entryA.id) and entryB or entryA
            if winner then DB.addPoints(ev.id, winner.citizenid, Arrancada.points.win, 'vitoria') end
            if loser then DB.addPoints(ev.id, loser.citizenid, Arrancada.points.loss, 'derrota') end
        end
    end

    local countsWin = (ev.mode == 'duel' or ev.mode == 'dupla')

    local function applyResult(entry, lane, won)
        if not entry or not entry.plate or entry.plate == '' then return end

        pcall(function()
            exports.srv1_oficina:addWear(entry.plate, 1)

            if ev.mode ~= 'test' and lane and lane.et and not lane.foul and not lane.dnf then
                exports.srv1_oficina:addResult(
                    entry.plate, entry.citizenid, won, lane.et, entry.vehicle)
            end
        end)
    end

    applyResult(entryA, result.a, countsWin and result.winner == 'a')
    applyResult(entryB, result.b, countsWin and result.winner == 'b')

    if ev.mode ~= 'test' then
        local function tryRecord(entry, lane)
            if not entry or not lane or not lane.et or lane.foul or lane.dnf then return end
            local et = fmt3(lane.et)
            local best = DB.bestRecord(ev.track, ev.class)
            if best and tonumber(best) <= et then return end

            DB.addRecord(ev.track, ev.class, entry, et, fmt2(lane.trap), fmt3(lane.rt), run.id)
            if pointsOn then DB.addPoints(ev.id, entry.citizenid, Arrancada.points.record, 'recorde') end
            notifyEntry(ev, entry, ('NOVO RECORDE da pista: %.3fs'):format(et), 'success')
        end

        tryRecord(entryA, result.a)
        tryRecord(entryB, result.b)
    end

    if entryA then
        notifyEntry(ev, entryA, ('%s | %s'):format(laneText(entryA.name, result.a), result.winner == 'a' and 'VITORIA' or (result.winner == 'b' and 'DERROTA' or 'EMPATE')))
    end
    if entryB then
        notifyEntry(ev, entryB, ('%s | %s'):format(laneText(entryB.name, result.b), result.winner == 'b' and 'VITORIA' or (result.winner == 'a' and 'DERROTA' or 'EMPATE')))
    end

    if ev.mode == 'duel' then
        nextRound(ev)
    elseif ev.mode == 'dupla' then
        Double.onRunDone(ev, run, result)
    else
        if not currentRun(ev) then finishEvent(ev) end
    end
end

-- ---------------------------------------------------------------- comandos

local function cmdInfo(src)
    if not active then
        reply(src, 'Nenhum evento ativo.')
        return
    end

    local lines = {
        ('Evento #%d — %s / %s / %s'):format(active.id, active.track, active.mode, active.class),
        ('Status: %s | inscritos: %d'):format(active.status, #entryList(active)),
    }

    local run = currentRun(active)
    if run then
        local a = run.entry_a and active.entries[tonumber(run.entry_a)]
        local b = run.entry_b and active.entries[tonumber(run.entry_b)]
        lines[#lines + 1] = ('Proxima bateria: %s x %s'):format(a and a.name or 'bye', b and b.name or 'bye')
    end

    if Timing.isActive() then lines[#lines + 1] = 'Bateria em andamento.' end
    if activeSeries and activeSeries.status == 'open' then
        lines[#lines + 1] = ('Campeonato: %s (proxima etapa %d)'):format(
            activeSeries.name, tonumber(DB.nextStageNo(activeSeries.id)) or 1
        )
    end

    reply(src, table.concat(lines, '\n'))
end

local function cmdBracket(src)
    if not active then reply(src, 'Nenhum evento ativo.'); return end

    local lines = {}
    for _, r in ipairs(roundRuns(active, active.round)) do
        local a = r.entry_a and active.entries[tonumber(r.entry_a)]
        local b = r.entry_b and active.entries[tonumber(r.entry_b)]
        lines[#lines + 1] = ('[%s] R%d #%d: %s x %s [%s]'):format(
            (r.bracket or 'wb'):upper(), tonumber(r.round_no), r.id,
            a and a.name or 'bye',
            b and b.name or 'bye',
            r.status
        )
    end

    if #lines == 0 then lines[1] = 'Chave ainda nao sorteada.' end
    reply(src, table.concat(lines, '\n'))
end

local function cmdCreate(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if active and active.status ~= 'finished' then
        reply(src, 'ja existe evento ativo; finalize o atual antes', 'error')
        return
    end
    active = nil

    local track = args[2]
    local mode = args[3]
    local class = args[4] or 'livre'

    if not track or not Arrancada.modes[mode] then
        reply(src, 'uso: /arr criar <lsia|sandy> <solo|duel|test> [classe]', 'error')
        return
    end

    local validTrack = false
    for _, t in ipairs(Arrancada.tracks) do if t == track then validTrack = true end end
    if not validTrack then reply(src, 'pista invalida', 'error'); return end
    if not Arrancada.classes[class] then reply(src, 'classe invalida', 'error'); return end

    local seriesId, stageNo = nil, 0
    if activeSeries and activeSeries.status == 'open'
        and activeSeries.track == track and activeSeries.class == class then
        seriesId = tonumber(activeSeries.id)
        stageNo = tonumber(DB.nextStageNo(seriesId)) or 0
    end

    local id = DB.createEvent(track, mode, class, src == 0 and 'console' or GetPlayerName(src), seriesId, stageNo)
    if not id then reply(src, 'erro ao criar evento', 'error'); return end

    active = loadEvent(tonumber(id))

    local extra = ''
    if seriesId then
        extra = (' | etapa %d de %s'):format(stageNo, activeSeries.name)
    end
    reply(src, ('Evento #%d criado (%s/%s/%s)%s. Use /arr abrir.'):format(active.id, track, mode, class, extra), 'success')
end

local function cmdOpen(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not active or active.status ~= 'draft' then reply(src, 'evento nao esta em rascunho', 'error'); return end

    active.status = 'entries_open'
    DB.setEventStatus(active.id, 'entries_open')
    reply(src, 'Inscricoes abertas.', 'success')
end

local function cmdClose(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not active or active.status ~= 'entries_open' then reply(src, 'inscricoes nao estao abertas', 'error'); return end

    active.status = 'entries_closed'
    DB.setEventStatus(active.id, 'entries_closed')
    reply(src, 'Inscricoes fechadas.', 'success')
end

local function cmdPair(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not active or active.status ~= 'entries_closed' then reply(src, 'feche as inscricoes primeiro', 'error'); return end

    local list = entryList(active)
    local mode = Arrancada.modes[active.mode]
    local min = mode.bracket and 2 or 1
    if #list < min then reply(src, ('inscritos insuficientes (%d)'):format(#list), 'error'); return end

    if active.mode == 'dupla' then
        active.round = 1
        active.runs = {}
        active.status = 'running'
        DB.setEventStatus(active.id, 'running')

        Double.init(active, list, function(champion)
            if champion then
                notifyEntry(active, champion, 'CAMPEAO da dupla eliminacao.', 'success')
            end
            finishEvent(active)
        end)

        reply(src, ('Chave de dupla eliminacao montada com %d inscrito(s). Use /arr chamar e /arr iniciar.'):format(#list), 'success')
        return
    end

    local pairsList = mode.bracket and Bracket.pair(list) or Bracket.solo(list)

    active.round = 1
    active.runs = {}

    for _, p in ipairs(pairsList) do
        local id = DB.createRun(active.id, 1, p.a.id, p.b and p.b.id or nil)
        if id then
            active.runs[tonumber(id)] = {
                id = tonumber(id),
                event_id = active.id,
                round_no = 1,
                entry_a = p.a.id,
                entry_b = p.b and p.b.id or nil,
                status = 'scheduled',
            }
        end
    end

    active.status = 'running'
    DB.setEventStatus(active.id, 'running')

    resolveByes(active)
    reply(src, ('Chave sorteada: %d bateria(s). Use /arr chamar e /arr iniciar.'):format(#pairsList), 'success')
end

local function cmdCall(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return end
    if Timing.isActive() then reply(src, 'bateria em andamento', 'error'); return end

    local run = currentRun(active)
    if not run then reply(src, 'nenhuma bateria pendente', 'error'); return end

    local entryA = run.entry_a and active.entries[tonumber(run.entry_a)]
    local entryB = run.entry_b and active.entries[tonumber(run.entry_b)]
    local srcA = entryA and srcForCitizen(entryA.citizenid) or nil
    local srcB = entryB and srcForCitizen(entryB.citizenid) or nil

    if srcA then TriggerClientEvent('srv1_arrancada:tp', srcA, active.track, -6.0, -5.0) end
    if srcB then TriggerClientEvent('srv1_arrancada:tp', srcB, active.track, -6.0, 5.0) end

    reply(src, ('Chamados: %s x %s'):format(entryA and entryA.name or '?', entryB and entryB.name or '?'), 'success')
end

local function cmdStart(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return end
    if Timing.isActive() then reply(src, 'bateria em andamento', 'error'); return end

    local run = currentRun(active)
    if not run then reply(src, 'nenhuma bateria pendente', 'error'); return end

    local entryA = run.entry_a and active.entries[tonumber(run.entry_a)]
    local entryB = run.entry_b and active.entries[tonumber(run.entry_b)]
    local srcA = entryA and srcForCitizen(entryA.citizenid) or nil
    local srcB = entryB and srcForCitizen(entryB.citizenid) or nil

    if not srcA then reply(src, 'piloto da faixa A offline', 'error'); return end
    if entryB and not srcB then reply(src, 'piloto da faixa B offline', 'error'); return end

    local ok, track = pcall(function() return trackInfo(active.track) end)
    if not ok or not track then reply(src, 'pista indisponivel', 'error'); return end

    DB.startRun(run.id)
    run.status = 'running'

    local started, err = Timing.begin({
        eventId = active.id,
        runId = run.id,
        track = track,
        laneA = entryA and { src = srcA, entryId = entryA.id, name = entryA.name } or nil,
        laneB = entryB and { src = srcB, entryId = entryB.id, name = entryB.name } or nil,
        onDone = function(result) onRunDone(active, run, result) end,
    })

    if not started then
        run.status = 'scheduled'
        DB.resetRun(run.id)
        Bets.refund(run.id)

        local wager = DB.wagerForRun(run.id)
        if wager then DB.markWager(run.id, 'canceled', nil) end
        reply(src, err or 'erro ao iniciar', 'error')
    end
end

local function cmdCancel(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
    if not Timing.isActive() then reply(src, 'nenhuma bateria ativa', 'error'); return end

    Timing.cancel()
    reply(src, 'Bateria cancelada.', 'warning')
end

local function cmdFinish(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return false end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return false end
    if Timing.isActive() then reply(src, 'cancele a bateria antes de encerrar', 'error'); return false end
    if active.status == 'finished' then reply(src, 'evento ja encerrado', 'error'); return false end

    finishEvent(active)
    reply(src, ('Evento #%d encerrado. Premio: R$ %d'):format(active.id, tonumber(active.prizePool) or 0), 'success')
    return true
end

local function findEntry(arg)
    if not active then return nil end

    local id = tonumber(arg)
    if id and active.entries[id] then return active.entries[id] end

    local cid = tostring(arg or ''):upper()
    for _, e in pairs(active.entries) do
        if e.citizenid == cid then return e end
    end
    return nil
end

local function cmdDq(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return false end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return false end
    if Timing.isActive() then reply(src, 'cancele a bateria antes de desclassificar', 'error'); return false end

    local entry = findEntry(args[2])
    if not entry then reply(src, 'uso: /arr dq <id|citizenid>', 'error'); return false end

    entry.status = 'dq'
    DB.setEntryStatus(entry.id, 'dq')

    -- Baterias pendentes que envolvem o desclassificado viram W.O. para o outro.
    for _, r in pairs(active.runs) do
        if r.status == 'scheduled'
            and (tonumber(r.entry_a) == entry.id or tonumber(r.entry_b) == entry.id) then
            local otherId = tonumber(r.entry_a) == entry.id and r.entry_b or r.entry_a
            r.status = 'finished'
            r.winner = otherId

            DB.finishRun(r.id, { winner = otherId, status = 'finished' })

            if otherId and (active.mode == 'duel' or active.mode == 'dupla') then
                pcall(function()
                    Double.onRunDone(active, r, {
                        winner = tonumber(r.entry_a) == tonumber(otherId) and 'a' or 'b',
                    })
                end)
            end
        end
    end

    if active.mode == 'duel' then pcall(function() nextRound(active) end) end

    notifyEntry(active, entry, 'Voce foi desclassificado do evento.', 'error')
    reply(src, ('%s desclassificado (W.O. aplicado nas baterias pendentes).'):format(entry.name), 'warning')
    return true
end

local function cmdResult(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return false end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return false end
    if Timing.isActive() then reply(src, 'cancele a bateria antes de editar o resultado', 'error'); return false end

    local runId = tonumber(args[2])
    local run = runId and active.runs[runId]
    if not run then reply(src, 'uso: /arr resultado <bateria> <a|b|0> [etA] [etB]', 'error'); return false end

    local side = tostring(args[3] or ''):lower()
    local winner = nil
    if side == 'a' then winner = tonumber(run.entry_a) end
    if side == 'b' then winner = tonumber(run.entry_b) end

    local etA = tonumber(args[4]) or tonumber(run.et_a)
    local etB = tonumber(args[5]) or tonumber(run.et_b)

    run.winner = winner
    run.et_a = etA and ('%.3f'):format(etA) or nil
    run.et_b = etB and ('%.3f'):format(etB) or nil
    run.status = 'finished'

    DB.editRunResult(run.id, { winner = winner, etA = run.et_a, etB = run.et_b, status = 'finished' })
    reply(src, ('Bateria #%d atualizada (vencedor: %s).'):format(run.id, side == '0' and 'nenhum' or side:upper()), 'success')
    return true
end

local function cmdEntryManual(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return false end
    if not active or (active.status ~= 'entries_open' and active.status ~= 'draft') then
        reply(src, 'abra as inscricoes antes de inscrever alguem', 'error')
        return false
    end

    local alvo = tonumber(args[2])
    local player, cid, name

    if alvo then
        local p = playerData(alvo)
        if not p then reply(src, 'jogador nao encontrado', 'error'); return false end
        player, cid, name = alvo, p.citizenid, p.name
    else
        local q = exports.qbx_core:GetPlayerByCitizenId(tostring(args[2] or ''))
        if not q then reply(src, 'uso: /arr inscrever <id|citizenid>', 'error'); return false end
        cid = q.PlayerData.citizenid
        name = ('%s %s'):format(
            (q.PlayerData.charinfo or {}).firstname or '', (q.PlayerData.charinfo or {}).lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
        if name == '' then name = cid end
    end

    if active.byCitizen[cid] then reply(src, 'ja inscrito', 'error'); return false end

    local vehicle, plate = 'manual', ''
    if player then
        local ped = GetPlayerPed(player)
        local veh = ped and GetVehiclePedIsIn(ped, false) or 0
        if veh and veh ~= 0 then
            vehicle = GetDisplayNameFromVehicleModel(GetEntityModel(veh)) or 'manual'
            local ok, p = pcall(function() return exports.qbx_vehicles:GetPlate(veh) end)
            plate = ok and tostring(p or '') or ''
        end
    end

    local id = DB.addEntry(active.id, cid, name, vehicle, plate)
    if not id then reply(src, 'erro ao inscrever', 'error'); return false end

    local e = { id = tonumber(id), citizenid = cid, name = name, vehicle = vehicle, plate = plate, status = 'confirmed' }
    active.entries[e.id] = e
    active.byCitizen[cid] = e

    reply(src, ('%s inscrito manualmente (%s).'):format(name, vehicle), 'success')
    return true
end

local function cmdFee(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return false end
    if not active then reply(src, 'nenhum evento ativo', 'error'); return false end

    local fee = tonumber(args[2])
    local prize = tonumber(args[3])
    if not fee then reply(src, 'uso: /arr taxa <inscricao> [premio]', 'error'); return false end
    if fee < 0 or (prize and prize < 0) then reply(src, 'valor invalido', 'error'); return false end

    active.entryFee = math.floor(fee)
    if prize then active.prizePool = math.floor(prize) end
    DB.setEventFee(active.id, active.entryFee, active.prizePool)

    reply(src, ('Taxa R$ %d | premio R$ %d.'):format(active.entryFee, active.prizePool), 'success')
    return true
end

local function cmdDiag(src)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end

    local lines = { 'Diagnostico da arrancada' }

    for _, id in ipairs(Arrancada.tracks) do
        local ok, t = pcall(function() return trackInfo(id) end)
        if ok and t then
            lines[#lines + 1] = ('pista %s: %.2f m | rumo %.1f | calibrada %s'):format(
                id, tonumber(t.distance) or 0, tonumber(t.bearing) or 0,
                t.calibrated and 'sim' or 'NAO')
        else
            lines[#lines + 1] = ('pista %s: INDISPONIVEL'):format(id)
        end
    end

    local function count(table)
        local ok, n = pcall(function()
            return MySQL.scalar.await('SELECT COUNT(*) FROM ' .. table)
        end)
        return ok and tonumber(n) or -1
    end

    lines[#lines + 1] = ('eventos %d | inscritos %d | baterias %d | apostas %d | series %d'):format(
        count('srv1_drag_events'), count('srv1_drag_entries'), count('srv1_drag_runs'),
        count('srv1_drag_bets'), count('srv1_drag_series'))

    if active then
        lines[#lines + 1] = ('ativo: #%d %s/%s/%s (%s) | %d inscrito(s)'):format(
            active.id, active.track, active.mode, active.class, active.status, #entryList(active))
    else
        lines[#lines + 1] = 'ativo: nenhum'
    end

    lines[#lines + 1] = ('timing: %s | serie: %s'):format(
        Timing.isActive() and 'EM ANDAMENTO' or 'livre',
        activeSeries and activeSeries.name or 'nenhuma')

    reply(src, table.concat(lines, '\n'))
end

local function cmdRanking(src)
    local rows = DB.ranking(10)
    local lines = { 'Ranking (geral)' }
    for i, r in ipairs(rows or {}) do
        lines[#lines + 1] = ('%d. %s — %d pts (%d eventos)'):format(
            i, r.name or r.citizenid, tonumber(r.points) or 0, tonumber(r.events) or 0
        )
    end
    if #lines == 1 then lines[2] = 'sem pontos ainda' end
    reply(src, table.concat(lines, '\n'))
end

local function cmdRecords(src, args)
    local track = args[2] or (active and active.track) or 'lsia'
    local class = args[3] or (active and active.class) or 'livre'

    local rows = DB.records(track, class, 10)
    local lines = { ('Recordes %s / %s'):format(track, class) }
    for i, r in ipairs(rows or {}) do
        lines[#lines + 1] = ('%d. %s — %.3fs (%.0f km/h)'):format(i, r.name, tonumber(r.et) or 0, tonumber(r.trap) or 0)
    end
    if #lines == 1 then lines[2] = 'sem recorde ainda' end
    reply(src, table.concat(lines, '\n'))
end

local function cmdSeries(src, args)
    if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end

    local sub = (args[2] or 'info'):lower()

    if sub == 'criar' then
        if activeSeries and activeSeries.status == 'open' then
            reply(src, ('ja existe campeonato aberto: %s'):format(activeSeries.name), 'error')
            return
        end

        local n = #args
        if n < 5 then
            reply(src, 'uso: /arr serie criar <nome> <pista> <classe>', 'error')
            return
        end

        local class = args[n]
        local track = args[n - 1]
        local name = table.concat(args, ' ', 3, n - 2)

        local validTrack = false
        for _, t in ipairs(Arrancada.tracks) do if t == track then validTrack = true end end
        if not validTrack or not Arrancada.classes[class] then
            reply(src, 'pista ou classe invalida', 'error')
            return
        end
        if name == '' then reply(src, 'nome vazio', 'error'); return end

        local id = DB.createSeries(name, track, class, src == 0 and 'console' or GetPlayerName(src))
        if not id then reply(src, 'erro ao criar campeonato', 'error'); return end

        activeSeries = DB.getSeries(tonumber(id))
        reply(src, ('Campeonato #%d "%s" criado (%s/%s).'):format(activeSeries.id, name, track, class), 'success')
    elseif sub == 'encerrar' then
        if not activeSeries or activeSeries.status ~= 'open' then
            reply(src, 'nenhum campeonato aberto', 'error')
            return
        end

        DB.finishSeries(activeSeries.id)
        activeSeries.status = 'finished'
        reply(src, ('Campeonato "%s" encerrado.'):format(activeSeries.name), 'success')
    else
        if not activeSeries then
            reply(src, 'nenhum campeonato cadastrado. Use /arr serie criar <nome> <pista> <classe>')
            return
        end

        local stages = DB.seriesStages(activeSeries.id) or {}
        reply(src, ('Campeonato #%d "%s" | %s/%s | %s | %d etapa(s)'):format(
            activeSeries.id, activeSeries.name, activeSeries.track, activeSeries.class,
            activeSeries.status, #stages
        ))
    end
end

RegisterCommand('arr', function(src, args)
    local sub = (args[1] or 'info'):lower()

    if sub == 'criar' then cmdCreate(src, args)
    elseif sub == 'abrir' then cmdOpen(src)
    elseif sub == 'fechar' then cmdClose(src)
    elseif sub == 'parear' then cmdPair(src)
    elseif sub == 'chamar' then cmdCall(src)
    elseif sub == 'iniciar' then cmdStart(src)
    elseif sub == 'cancelar' then cmdCancel(src)
    elseif sub == 'finalizar' then cmdFinish(src)
    elseif sub == 'dq' then cmdDq(src, args)
    elseif sub == 'resultado' then cmdResult(src, args)
    elseif sub == 'inscrever' then cmdEntryManual(src, args)
    elseif sub == 'taxa' then cmdFee(src, args)
    elseif sub == 'chave' then cmdBracket(src)
    elseif sub == 'diag' then cmdDiag(src)
    elseif sub == 'serie' then cmdSeries(src, args)
    elseif sub == 'ranking' then cmdRanking(src)
    elseif sub == 'recordes' then cmdRecords(src, args)
    elseif sub == 'painel' then
        if not isStaff(src) then reply(src, 'sem permissao', 'error'); return end
        if src ~= 0 then TriggerClientEvent('srv1_arrancada:panel', src) end
    elseif sub == 'menu' then
        if src ~= 0 then TriggerClientEvent('srv1_arrancada:menu', src) else cmdInfo(src) end
    else
        if src == 0 then
            cmdInfo(src)
        elseif isStaff(src) then
            -- staff: /arr abre o painel completo (todas as abas), mesmo sem evento ativo
            TriggerClientEvent('srv1_arrancada:panel', src)
        else
            TriggerClientEvent('srv1_arrancada:menu', src)
        end
    end
end, false)

-- ---------------------------------------------------------------- callbacks

lib.callback.register('srv1_arrancada:state', function(src)
    if not active then return nil end

    local runs = {}
    for _, r in pairs(active.runs) do
        local a = r.entry_a and active.entries[tonumber(r.entry_a)]
        local b = r.entry_b and active.entries[tonumber(r.entry_b)]
        runs[#runs + 1] = {
            id = r.id,
            round = tonumber(r.round_no),
            status = r.status,
            winner = r.winner,
            a = a and a.name or nil,
            b = b and b.name or nil,
            etA = tonumber(r.et_a),
            etB = tonumber(r.et_b),
        }
    end
    table.sort(runs, function(x, y)
        if x.round == y.round then return x.id < y.id end
        return x.round < y.round
    end)

    local p = playerData(src)
    local mine = p and active.byCitizen[p.citizenid] or nil

    local run = currentRun(active)
    local canWager = false
    local wager = nil

    if run then
        local ea = run.entry_a and active.entries[tonumber(run.entry_a)]
        local eb = run.entry_b and active.entries[tonumber(run.entry_b)]

        local side = nil
        if p and ea and ea.citizenid == p.citizenid then side = 'a' end
        if p and eb and eb.citizenid == p.citizenid then side = 'b' end

        canWager = side ~= nil and ea and eb
            and ea.plate and ea.plate ~= '' and eb.plate and eb.plate ~= ''

        local w = DB.wagerForRun(run.id)
        if w then
            wager = {
                status = w.status,
                myAccepted = side and w['plate_' .. side] ~= nil or false,
                otherAccepted = side and w[(side == 'a' and 'plate_b' or 'plate_a')] ~= nil or false,
            }
        end
    end

    return {
        id = active.id,
        track = active.track,
        mode = active.mode,
        class = active.class,
        status = active.status,
        entries = #entryList(active),
        mine = mine and { id = mine.id, name = mine.name, vehicle = mine.vehicle } or nil,
        runs = runs,
        isStaff = isStaff(src),
        canWager = canWager,
        wager = wager,
    }
end)

lib.callback.register('srv1_arrancada:join', function(src, vehicle, plate)
    if not active or active.status ~= 'entries_open' then return false, 'inscricoes fechadas' end

    local p = playerData(src)
    if not p then return false, 'jogador invalido' end
    if active.byCitizen[p.citizenid] then return false, 'ja inscrito' end
    if #entryList(active) >= Arrancada.limits.maxEntries then return false, 'lotado' end

    local label = tostring(vehicle or 'n/d'):sub(1, 64)
    local plateStr = tostring(plate or ''):gsub('%s+$', ''):upper():sub(1, 15)

    local fee = tonumber(active.entryFee) or 0
    local cashPaid, bankPaid = 0, 0

    if fee > 0 then
        local paid, c, b, missing = Pay.charge(src, fee, 'arrancada-inscricao')
        if not paid then
            return false, ('faltam R$ %d para a taxa de inscricao'):format(missing)
        end
        cashPaid, bankPaid = c, b
    end

    local id = DB.addEntry(active.id, p.citizenid, p.name, label, plateStr, cashPaid, bankPaid)
    if not id then
        if fee > 0 then Pay.refund(src, cashPaid, bankPaid, 'estorno-inscricao') end
        return false, 'erro ao inscrever'
    end

    local e = {
        id = tonumber(id), citizenid = p.citizenid, name = p.name,
        vehicle = label, plate = plateStr, status = 'confirmed',
        cash_paid = cashPaid, bank_paid = bankPaid,
    }
    active.entries[e.id] = e
    active.byCitizen[e.citizenid] = e

    return true, 'inscrito'
end)

lib.callback.register('srv1_arrancada:leave', function(src)
    if not active or active.status ~= 'entries_open' then return false, 'inscricoes fechadas' end

    local p = playerData(src)
    if not p then return false, 'jogador invalido' end

    local e = active.byCitizen[p.citizenid]
    if not e then return false, 'nao inscrito' end

    DB.removeEntry(e.id)
    active.entries[e.id] = nil
    active.byCitizen[p.citizenid] = nil

    local cash = tonumber(e.cash_paid) or 0
    local bank = tonumber(e.bank_paid) or 0
    if cash + bank > 0 then
        Pay.refund(src, cash, bank, 'estorno-inscricao')
    end

    return true, 'fora da inscricao'
end)

lib.callback.register('srv1_arrancada:ranking', function()
    return DB.ranking(10)
end)

lib.callback.register('srv1_arrancada:records', function(_, track, class)
    return DB.records(track or 'lsia', class or 'livre', 10)
end)

-- ---------------------------------------------------------------- painel NUI

local function panelSnapshot(src)
    local data = {
        ok = true,
        isStaff = isStaff(src),
        entries = {},
        runs = {},
        ranking = DB.ranking(10) or {},
        records = {},
        npcs = NPCS.snapshot(),
        points = Points.all(),
        test = lastTest,
        testActive = Timing.isActive(),
    }

    if active then
        data.event = {
            id = active.id,
            track = active.track,
            mode = active.mode,
            class = active.class,
            status = active.status,
            round = active.round,
            entryFee = active.entryFee,
            prizePool = active.prizePool,
            prizePaid = active.prizePaid,
        }

        for _, e in ipairs(entryList(active)) do
            data.entries[#data.entries + 1] = {
                id = e.id,
                name = e.name,
                vehicle = e.vehicle,
                status = e.status,
            }
        end

        local runs = {}
        for _, r in pairs(active.runs) do
            local a = r.entry_a and active.entries[tonumber(r.entry_a)]
            local b = r.entry_b and active.entries[tonumber(r.entry_b)]

            runs[#runs + 1] = {
                id = r.id,
                round = tonumber(r.round_no),
                bracket = r.bracket or 'wb',
                status = r.status,
                a = a and a.name or nil,
                b = b and b.name or nil,
                aId = a and a.id or nil,
                bId = b and b.id or nil,
                winner = r.winner and tonumber(r.winner) or nil,
                etA = tonumber(r.et_a),
                etB = tonumber(r.et_b),
                rtA = tonumber(r.rt_a),
                rtB = tonumber(r.rt_b),
            }
        end

        table.sort(runs, function(x, y)
            if x.round == y.round then return x.id < y.id end
            return x.round < y.round
        end)
        data.runs = runs

        data.records = DB.records(active.track, active.class, 10) or {}

        local run = currentRun(active)
        if run then
            data.bets = Bets.summary(run.id)
            local ea = run.entry_a and active.entries[tonumber(run.entry_a)]
            local eb = run.entry_b and active.entries[tonumber(run.entry_b)]
            data.bets.a = ea and ea.name or nil
            data.bets.b = eb and eb.name or nil
            data.bets.rake = Arrancada.bets.rake
        end

        local ok, track = pcall(function()
            return trackInfo(active.track)
        end)
        if ok and track then data.track = track end
    else
        data.records = DB.records('lsia', 'livre', 10) or {}
    end

    if activeSeries then
        data.series = {
            id = tonumber(activeSeries.id),
            name = activeSeries.name,
            track = activeSeries.track,
            class = activeSeries.class,
            status = activeSeries.status,
            stages = DB.seriesStages(activeSeries.id) or {},
            standings = DB.seriesStandings(activeSeries.id, 20) or {},
        }
    end

    -- Aba "Mapa": estado de calibração de todas as pistas (server-side, já com
    -- o que está em data/calibration.json).
    data.tracks = {}
    for _, id in ipairs(Arrancada.tracks) do
        local ok, t = pcall(function()
            return trackInfo(id)
        end)
        if ok and t then data.tracks[#data.tracks + 1] = t end
    end

    data.blips = BlipPositions()

    return data
end

lib.callback.register('srv1_arrancada:panel', function(src)
    if not isStaff(src) then return { ok = false, msg = 'sem permissao' } end
    return panelSnapshot(src)
end)

lib.callback.register('srv1_arrancada:panelAction', function(src, name, args)
    if not isStaff(src) then return { ok = false, msg = 'sem permissao' } end
    args = args or {}

    if type(name) == 'string' and name:sub(1, 4) == 'npc_' then
        local ok, msg = NPCS.apply(name:sub(5), args)
        return { ok = ok, msg = msg }
    end

    if name == 'create' then
        local beforeId = active and active.id or nil
        cmdCreate(src, { 'criar', args.track, args.mode, args.class or 'livre' })
        local ok = active ~= nil and active.status == 'draft' and active.id ~= beforeId
        return { ok = ok, msg = ok and ('Evento #%d criado'):format(active.id) or 'nao criou o evento' }
    elseif name == 'open' then
        local before = active and active.status or nil
        cmdOpen(src)
        local ok = before ~= 'entries_open' and active ~= nil and active.status == 'entries_open'
        return { ok = ok, msg = ok and 'Inscricoes abertas' or 'falhou' }
    elseif name == 'close' then
        local before = active and active.status or nil
        cmdClose(src)
        local ok = before == 'entries_open' and active ~= nil and active.status == 'entries_closed'
        return { ok = ok, msg = ok and 'Inscricoes fechadas' or 'falhou' }
    elseif name == 'pair' then
        local before = active and active.status or nil
        cmdPair(src)
        local ok = before == 'entries_closed' and active ~= nil and next(active.runs) ~= nil
        return { ok = ok, msg = ok and 'Chave sorteada' or 'falhou' }
    elseif name == 'call' then
        local hasRun = active ~= nil and currentRun(active) ~= nil
        cmdCall(src)
        return { ok = hasRun, msg = hasRun and 'Par chamado' or 'sem bateria pendente' }
    elseif name == 'start' then
        cmdStart(src)
        local ok = Timing.isActive()
        return { ok = ok, msg = ok and 'Bateria iniciada' or 'falhou' }
    elseif name == 'cancel' then
        cmdCancel(src)
        local ok = not Timing.isActive()
        return { ok = ok, msg = ok and 'Bateria cancelada' or 'falhou' }
    elseif name == 'finish' then
        if not active then return { ok = false, msg = 'nenhum evento ativo' } end
        local ok = cmdFinish(src)
        return { ok = ok, msg = ok and ('evento #%d encerrado'):format(active.id) or 'nao encerrou' }
    elseif name == 'dq' then
        local ok = cmdDq(src, { 'dq', tostring(args.entryId or '') })
        return { ok = ok, msg = ok and 'desclassificado' or 'nao foi possivel' }
    elseif name == 'editResult' then
        local ok = cmdResult(src, {
            'resultado', tostring(args.runId or ''),
            tostring(args.winner or ''),
            args.etA and tostring(args.etA) or nil,
            args.etB and tostring(args.etB) or nil,
        })
        return { ok = ok, msg = ok and 'resultado atualizado' or 'nao foi possivel' }
    elseif name == 'manualEntry' then
        local ok = cmdEntryManual(src, { 'inscrever', tostring(args.target or '') })
        return { ok = ok, msg = ok and 'inscrito manualmente' or 'nao foi possivel' }
    elseif name == 'setFee' then
        local ok = cmdFee(src, { 'taxa', tostring(args.fee or 0), args.prize and tostring(args.prize) or nil })
        return { ok = ok, msg = ok and ('taxa R$ %d / premio R$ %d'):format(active.entryFee, active.prizePool) or 'nao foi possivel' }
    elseif name == 'trackSave' then
        local id = tostring(args.track or '')
        local origin = {
            x = tonumber(args.x), y = tonumber(args.y), z = tonumber(args.z),
        }
        local ok, msg = SaveTrackCalibration(id, origin, tonumber(args.bearing))
        return { ok = ok, msg = ok and ('pista %s salva'):format(id) or (msg or 'falhou') }
    elseif name == 'blipSave' then
        local id = tostring(args.blip or '')
        local ok, msg = SaveBlipPosition(id, args.x, args.y, args.z)
        return { ok = ok, msg = ok and ('blip de %s salvo'):format(id) or (msg or 'falhou') }
    elseif name == 'blipReset' then
        local id = tostring(args.blip or '')
        local ok, msg = ResetBlipPosition(id)
        return { ok = ok, msg = ok and ('blip de %s restaurado'):format(id) or (msg or 'falhou') }
    elseif name == 'pointSave' then
        local ok, msg = Points.save(src, args.track, args.kind, args, args.index)
        return { ok = ok, msg = msg }
    elseif name == 'pointDelete' then
        local ok, msg = Points.remove(src, args.track, args.kind, args.index)
        return { ok = ok, msg = msg }
    elseif name == 'interactionSave' then
        local ok, msg = Points.saveInteraction(src, args.track, args.itype, args)
        return { ok = ok, msg = msg }
    elseif name == 'interactionDelete' then
        local ok, msg = Points.removeInteraction(src, args.track, args.index)
        return { ok = ok, msg = msg }
    elseif name == 'testStart' then
        if active then return { ok = false, msg = 'finalize o evento antes do teste' } end
        if Timing.isActive() then return { ok = false, msg = 'ja existe bateria ativa' } end

        local track = Tracks[tostring(args.track or '')]
        if not track then return { ok = false, msg = 'pista desconhecida' } end
        if GetPlayerPed(src) == 0 then return { ok = false, msg = 'jogador invalido' } end

        -- Pista com faixas: o proprio Timing.begin posiciona na faixa A.
        if not track.lanes then
            local startPoint = Points.get(track.id, 'start')
            local startD = 0.0
            if startPoint then
                local r = math.rad(track.bearing)
                startD = (startPoint.x - track.origin.x) * math.sin(r)
                    + (startPoint.y - track.origin.y) * math.cos(r)
            end

            TriggerClientEvent('srv1_arrancada:tp', src, track.id, startD - 4.0, 0.0)
            Wait(900)
        end

        local name = GetPlayerName(src) or 'staff'
        local ok, err = Timing.begin({
            eventId = nil,
            runId = nil,
            track = track,
            laneA = { src = src, entryId = 0, name = name },
            onDone = function(result)
                local lane = result.a
                lastTest = {
                    track = track.id,
                    name = name,
                    rt = lane and lane.rt or nil,
                    et = lane and lane.et or nil,
                    trap = lane and lane.trap or nil,
                    dnf = lane and lane.dnf or true,
                    checkpoints = lane and lane.checkpoints or 0,
                    finishedAt = os.date('%H:%M:%S'),
                }
                if lane and lane.et then
                    notify(src, ('Teste %s: ET %.3f s | RT %.3f s'):format(track.shortLabel or track.id, lane.et, lane.rt or 0.0), 'success', 9000)
                else
                    notify(src, ('Teste %s: nao completou (DNF)'):format(track.shortLabel or track.id), 'error', 9000)
                end
            end,
        })

        return {
            ok = ok,
            msg = ok and ('teste iniciado em %s'):format(track.shortLabel or track.id) or (err or 'falhou'),
        }
    elseif name == 'testStop' then
        if active then return { ok = false, msg = 'bateria de evento em andamento' } end
        if not Timing.isActive() then return { ok = false, msg = 'nenhum teste ativo' } end
        Timing.cancel()
        return { ok = true, msg = 'teste encerrado' }
    elseif name == 'testSpawn' then
        local track = Tracks[tostring(args.track or '')]
        if not track then return { ok = false, msg = 'pista desconhecida' } end

        if track.lanes and track.lanes.a then
            TriggerClientEvent('srv1_arrancada:tp', src, track.id,
                track.lanes.a.d or 0.0, track.lanes.a.l or 0.0)
        else
            local startPoint = Points.get(track.id, 'start')
            local d = 0.0
            if startPoint then
                local r = math.rad(track.bearing)
                d = (startPoint.x - track.origin.x) * math.sin(r)
                    + (startPoint.y - track.origin.y) * math.cos(r)
            end
            TriggerClientEvent('srv1_arrancada:tp', src, track.id, d - 4.0, 0.0)
        end

        return { ok = true, msg = ('teleportado para %s'):format(track.shortLabel or track.id) }
    end

    return { ok = false, msg = 'acao desconhecida' }
end)

lib.callback.register('srv1_arrancada:npcAction', function(src, action, data)
    if not isStaff(src) then return { ok = false, msg = 'sem permissao' } end
    local ok, msg = NPCS.apply(action, data)
    return { ok = ok, msg = msg }
end)

lib.callback.register('srv1_arrancada:npcList', function()
    return NPCS.effective()
end)

lib.callback.register('srv1_arrancada:betState', function(src)
    if not active or active.status ~= 'running' then return nil end

    local run = currentRun(active)
    if not run or not run.entry_b then return nil end

    local a = run.entry_a and active.entries[tonumber(run.entry_a)]
    local b = run.entry_b and active.entries[tonumber(run.entry_b)]
    if not a or not b then return nil end

    local summary = Bets.summary(run.id)
    local p = playerData(src)
    local mine = p and DB.betByCitizen(run.id, p.citizenid) or nil

    return {
        runId = run.id,
        a = a.name,
        b = b.name,
        closed = Timing.isActive(),
        min = Arrancada.bets.min,
        max = Arrancada.bets.max,
        pool = summary.pool,
        mine = mine and { lane = mine.lane, amount = tonumber(mine.amount), status = mine.status } or nil,
    }
end)

lib.callback.register('srv1_arrancada:placeBet', function(src, lane, amount)
    if not active or active.status ~= 'running' then
        return { ok = false, msg = 'evento nao esta em andamento' }
    end

    local run = currentRun(active)
    if not run then return { ok = false, msg = 'sem bateria aberta' } end

    local ok, msg = Bets.place(src, active, run, lane, amount)
    return { ok = ok, msg = msg }
end)

lib.callback.register('srv1_arrancada:claim', function(src)
    local ok, msg, total = Bets.claim(src)
    return { ok = ok, msg = msg, total = total or 0 }
end)

lib.callback.register('srv1_arrancada:analysis', function(src, runId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local staff = isStaff(src)
    local run = nil

    if runId then
        run = DB.getRun(tonumber(runId))
    else
        run = DB.lastRunForCitizen(p.citizenid)
    end

    if not run then return { ok = false, msg = 'sem corrida para analisar' } end

    run.id = tonumber(run.id)
    run.event_id = tonumber(run.event_id)

    local entryA = run.entry_a and DB.getEntry(tonumber(run.entry_a)) or nil
    local entryB = run.entry_b and DB.getEntry(tonumber(run.entry_b)) or nil

    local participant = (entryA and entryA.citizenid == p.citizenid)
        or (entryB and entryB.citizenid == p.citizenid)

    if not staff and not participant then
        return { ok = false, msg = 'sem acesso a essa corrida' }
    end

    local ev = DB.getEvent(run.event_id)
    local trackId = ev and ev.track or 'lsia'
    local okTrack, track = pcall(function()
        return trackInfo(trackId)
    end)

    local traces = {}
    for _, row in ipairs(DB.getTraces(run.id) or {}) do
        local ok, decoded = pcall(function() return json.decode(row.data) end)
        if ok and decoded then traces[row.lane] = decoded end
    end

    local listRows = staff and DB.recentRuns(10) or DB.recentRunsForCitizen(p.citizenid, 10)
    local list = {}
    for _, r in ipairs(listRows or {}) do
        list[#list + 1] = {
            id = tonumber(r.id),
            label = ('#%d R%d  %s x %s'):format(
                tonumber(r.id) or 0,
                tonumber(r.round_no) or 0,
                r.et_a and ('%.3f'):format(tonumber(r.et_a)) or 'DNF',
                r.et_b and ('%.3f'):format(tonumber(r.et_b)) or 'DNF'
            ),
        }
    end

    return {
        ok = true,
        isStaff = staff,
        run = {
            id = run.id,
            eventId = run.event_id,
            round = tonumber(run.round_no),
            bracket = run.bracket or 'wb',
            status = run.status,
            winner = run.winner and tonumber(run.winner) or nil,
            etA = tonumber(run.et_a), etB = tonumber(run.et_b),
            rtA = tonumber(run.rt_a), rtB = tonumber(run.rt_b),
            trapA = tonumber(run.trap_a), trapB = tonumber(run.trap_b),
            a = entryA and { id = tonumber(entryA.id), name = entryA.name, vehicle = entryA.vehicle } or nil,
            b = entryB and { id = tonumber(entryB.id), name = entryB.name, vehicle = entryB.vehicle } or nil,
        },
        track = okTrack and track or {
            id = trackId,
            label = trackId,
            distance = (trackId == 'sandy' and 201.17 or 402.34),
        },
        traces = traces,
        runs = list,
    }
end)

lib.callback.register('srv1_arrancada:wager', function(src)
    if not active or active.status ~= 'running' then
        return false, 'evento nao esta em andamento'
    end
    if Timing.isActive() then return false, 'bateria ja comecou' end

    local run = currentRun(active)
    if not run or not run.entry_b then return false, 'sem bateria 1x1 na fila' end

    local p = playerData(src)
    if not p then return false, 'jogador invalido' end

    local ea = run.entry_a and active.entries[tonumber(run.entry_a)]
    local eb = run.entry_b and active.entries[tonumber(run.entry_b)]

    local side, entry = nil, nil
    if ea and ea.citizenid == p.citizenid then side, entry = 'a', ea end
    if eb and eb.citizenid == p.citizenid then side, entry = 'b', eb end

    if not side or not entry then return false, 'voce nao esta nessa bateria' end
    if not entry.plate or entry.plate == '' then
        return false, 'seu carro nao tem placa registrada'
    end

    local wager = DB.wagerForRun(run.id)
    if not wager then
        DB.createWager(run.id, active.id, run.entry_a, run.entry_b, side, entry.plate)
    else
        if wager['plate_' .. side] then return false, 'voce ja aceitou a aposta' end
        if wager.status ~= 'pending' then return false, 'aposta ja fechada' end
        DB.setWagerSide(run.id, side, entry.plate)
    end

    local updated = DB.wagerForRun(run.id)
    if updated and updated.status == 'ready' then
        notifyEntry(active, ea, 'Aposta de carro fechada: quem vencer leva o carro do outro.', 'success')
        notifyEntry(active, eb, 'Aposta de carro fechada: quem vencer leva o carro do outro.', 'success')
        return true, 'aposta de carro fechada'
    end

    return true, 'carro na mesa; aguardando o adversario'
end)

-- ---------------------------------------------------------------- boot

CreateThread(function()
    Wait(2000)

    -- Bateria marcada como running de um restart anterior não tem thread de tempo: volta para a fila.
    pcall(function()
        MySQL.update.await("UPDATE srv1_drag_runs SET status = 'scheduled', started_at = NULL WHERE status = 'running'")
    end)

    activeSeries = DB.getOpenSeries() or DB.getLastSeries()

    local row = DB.getOpenEvent()
    if row then
        active = loadEvent(tonumber(row.id))
        if active then
            print(('[srv1_arrancada] evento #%d recuperado (%s/%s/%s)'):format(active.id, active.track, active.mode, active.class))
        end
    end
end)
