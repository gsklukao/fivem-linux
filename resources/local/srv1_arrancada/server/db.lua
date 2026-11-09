-- server/db.lua — acesso ao banco (oxmysql). Nenhuma decisão de dinheiro/tempo aqui.

DB = {}

function DB.createEvent(track, mode, class, createdBy, seriesId, stageNo)
    return MySQL.insert.await([[
        INSERT INTO srv1_drag_events (track, mode, class, created_by, status, series_id, stage_no)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { track, mode, class, createdBy, 'draft', seriesId, stageNo or 0 })
end

function DB.getEvent(id)
    return MySQL.single.await('SELECT * FROM srv1_drag_events WHERE id = ?', { id })
end

function DB.getOpenEvent()
    return MySQL.single.await([[
        SELECT * FROM srv1_drag_events
        WHERE status IN ('draft', 'entries_open', 'entries_closed', 'running')
        ORDER BY id DESC LIMIT 1
    ]])
end

function DB.setEventFee(id, fee, prize)
    return MySQL.update.await([[
        UPDATE srv1_drag_events SET entry_fee = ?, prize_pool = ? WHERE id = ?
    ]], { tonumber(fee) or 0, tonumber(prize) or 0, id })
end

function DB.markPrizePaid(id)
    return MySQL.update.await('UPDATE srv1_drag_events SET prize_paid = 1 WHERE id = ?', { id })
end

function DB.setEventStatus(id, status)
    if status == 'running' then
        return MySQL.update.await(
            'UPDATE srv1_drag_events SET status = ?, started_at = COALESCE(started_at, NOW()) WHERE id = ?',
            { status, id }
        )
    elseif status == 'finished' then
        return MySQL.update.await(
            'UPDATE srv1_drag_events SET status = ?, finished_at = NOW() WHERE id = ?',
            { status, id }
        )
    end

    return MySQL.update.await('UPDATE srv1_drag_events SET status = ? WHERE id = ?', { status, id })
end

function DB.addEntry(eventId, citizenid, name, vehicle, plate, cashPaid, bankPaid)
    local ok, id = pcall(function()
        return MySQL.insert.await([[
            INSERT INTO srv1_drag_entries
                (event_id, citizenid, name, vehicle, plate, cash_paid, bank_paid)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ]], {
            eventId, citizenid, name, vehicle, plate,
            tonumber(cashPaid) or 0, tonumber(bankPaid) or 0,
        })
    end)
    if not ok then return nil end
    return id
end

function DB.setEntryStatus(entryId, status)
    return MySQL.update.await('UPDATE srv1_drag_entries SET status = ? WHERE id = ?', { status, entryId })
end

function DB.removeEntry(entryId)
    return MySQL.update.await('DELETE FROM srv1_drag_entries WHERE id = ?', { entryId })
end

function DB.getEntries(eventId)
    return MySQL.query.await('SELECT * FROM srv1_drag_entries WHERE event_id = ? ORDER BY id ASC', { eventId })
end

function DB.createRun(eventId, roundNo, entryA, entryB, bracket, isReset)
    return MySQL.insert.await([[
        INSERT INTO srv1_drag_runs (event_id, round_no, entry_a, entry_b, status, bracket, is_reset)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { eventId, roundNo, entryA, entryB, 'scheduled', bracket or 'wb', isReset and 1 or 0 })
end

function DB.getRuns(eventId)
    return MySQL.query.await('SELECT * FROM srv1_drag_runs WHERE event_id = ? ORDER BY round_no ASC, id ASC', { eventId })
end

function DB.startRun(runId)
    return MySQL.update.await(
        "UPDATE srv1_drag_runs SET status = 'running', started_at = NOW() WHERE id = ?",
        { runId }
    )
end

function DB.finishRun(runId, d)
    return MySQL.update.await([[
        UPDATE srv1_drag_runs
        SET winner = ?, et_a = ?, et_b = ?, rt_a = ?, rt_b = ?, trap_a = ?, trap_b = ?,
            status = ?, finished_at = NOW()
        WHERE id = ?
    ]], {
        d.winner, d.etA, d.etB, d.rtA, d.rtB, d.trapA, d.trapB,
        d.status or 'finished', runId,
    })
end

function DB.editRunResult(runId, d)
    return MySQL.update.await([[
        UPDATE srv1_drag_runs
        SET winner = ?, et_a = ?, et_b = ?, status = ?
        WHERE id = ?
    ]], { d.winner, d.etA, d.etB, d.status or 'finished', runId })
end

function DB.abortRun(runId)
    return MySQL.update.await(
        "UPDATE srv1_drag_runs SET status = 'aborted', finished_at = NOW() WHERE id = ?",
        { runId }
    )
end

function DB.resetRun(runId)
    return MySQL.update.await(
        "UPDATE srv1_drag_runs SET status = 'scheduled', started_at = NULL, finished_at = NULL WHERE id = ?",
        { runId }
    )
end

function DB.addPoints(eventId, citizenid, points, reason)
    return MySQL.insert.await(
        'INSERT INTO srv1_drag_points (event_id, citizenid, points, reason) VALUES (?, ?, ?, ?)',
        { eventId, citizenid, points, reason }
    )
end

function DB.ranking(limit)
    return MySQL.query.await([[
        SELECT p.citizenid,
               COALESCE(MAX(e.name), p.citizenid) AS name,
               SUM(p.points) AS points,
               COUNT(DISTINCT p.event_id) AS events
        FROM srv1_drag_points p
        LEFT JOIN srv1_drag_entries e ON e.citizenid = p.citizenid
        GROUP BY p.citizenid
        ORDER BY points DESC
        LIMIT ?
    ]], { limit or 20 })
end

function DB.eventPoints(eventId)
    return MySQL.query.await([[
        SELECT citizenid, SUM(points) AS points
        FROM srv1_drag_points WHERE event_id = ?
        GROUP BY citizenid ORDER BY points DESC
    ]], { eventId })
end

function DB.bestRecord(track, class)
    return MySQL.scalar.await(
        'SELECT MIN(et) FROM srv1_drag_records WHERE track = ? AND class = ?',
        { track, class }
    )
end

function DB.addRecord(track, class, entry, et, trap, rt, runId)
    return MySQL.insert.await([[
        INSERT INTO srv1_drag_records (track, class, citizenid, name, vehicle, et, trap, rt, run_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], { track, class, entry.citizenid, entry.name, entry.vehicle, et, trap, rt, runId })
end

function DB.records(track, class, limit)
    return MySQL.query.await([[
        SELECT citizenid, name, vehicle, et, trap, rt, created_at
        FROM srv1_drag_records
        WHERE track = ? AND class = ?
        ORDER BY et ASC
        LIMIT ?
    ]], { track, class, limit or 10 })
end

function DB.recentRecords(track, limit)
    return MySQL.query.await([[
        SELECT class, citizenid, name, vehicle, et, trap, rt, created_at
        FROM srv1_drag_records
        WHERE track = ?
        ORDER BY et ASC
        LIMIT ?
    ]], { track, limit or 20 })
end

-- ---------------------------------------------------------------- apostas

function DB.addBet(eventId, runId, citizenid, name, lane, amount, odds, cashPaid, bankPaid)
    local ok, id = pcall(function()
        return MySQL.insert.await([[
            INSERT INTO srv1_drag_bets
                (event_id, run_id, citizenid, name, lane, amount, odds, cash_paid, bank_paid)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            eventId, runId, citizenid, name, lane, amount, odds,
            tonumber(cashPaid) or 0, tonumber(bankPaid) or 0,
        })
    end)
    if not ok then return nil end
    return id
end

function DB.betByCitizen(runId, citizenid)
    return MySQL.single.await(
        'SELECT * FROM srv1_drag_bets WHERE run_id = ? AND citizenid = ?',
        { runId, citizenid }
    )
end

function DB.pendingBets(runId)
    return MySQL.query.await(
        "SELECT * FROM srv1_drag_bets WHERE run_id = ? AND status = 'pending'",
        { runId }
    )
end

function DB.markBet(id, status, payout)
    return MySQL.update.await([[
        UPDATE srv1_drag_bets
        SET status = ?, payout = ?, settled_at = NOW()
        WHERE id = ? AND status = 'pending'
    ]], { status, payout, id })
end

function DB.betPool(runId)
    return MySQL.query.await([[
        SELECT lane, COUNT(*) AS n, COALESCE(SUM(amount), 0) AS total
        FROM srv1_drag_bets
        WHERE run_id = ? AND status IN ('pending', 'won', 'lost', 'claim')
        GROUP BY lane
    ]], { runId })
end

function DB.betList(runId)
    return MySQL.query.await([[
        SELECT name, lane, amount, odds, status, payout
        FROM srv1_drag_bets
        WHERE run_id = ?
        ORDER BY id DESC
        LIMIT 50
    ]], { runId })
end

function DB.claims(citizenid)
    return MySQL.query.await([[
        SELECT id, payout FROM srv1_drag_bets
        WHERE citizenid = ? AND status = 'claim' AND payout IS NOT NULL
    ]], { citizenid })
end

function DB.addPrize(eventId, citizenid, name, place, amount, status)
    return MySQL.insert.await([[
        INSERT INTO srv1_drag_prizes (event_id, citizenid, name, place, amount, status, paid_at)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {
        eventId, citizenid, name, place, amount, status or 'paid',
        status == 'claim' and nil or os.date('%Y-%m-%d %H:%M:%S'),
    })
end

function DB.prizeClaims(citizenid)
    return MySQL.query.await([[
        SELECT id, amount FROM srv1_drag_prizes
        WHERE citizenid = ? AND status = 'claim'
    ]], { citizenid })
end

function DB.payPrizeClaim(id)
    return MySQL.update.await([[
        UPDATE srv1_drag_prizes SET status = 'paid', paid_at = NOW()
        WHERE id = ? AND status = 'claim'
    ]], { id })
end

function DB.payClaim(id)
    return MySQL.update.await(
        "UPDATE srv1_drag_bets SET status = 'paid' WHERE id = ? AND status = 'claim'",
        { id }
    )
end


-- ---------------------------------------------------------------- campeonato

function DB.createSeries(name, track, class, createdBy)
    return MySQL.insert.await(
        'INSERT INTO srv1_drag_series (name, track, class, created_by, status) VALUES (?, ?, ?, ?, ?)',
        { name, track, class, createdBy, 'open' }
    )
end

function DB.getSeries(id)
    return MySQL.single.await('SELECT * FROM srv1_drag_series WHERE id = ?', { id })
end

function DB.getOpenSeries()
    return MySQL.single.await(
        "SELECT * FROM srv1_drag_series WHERE status = 'open' ORDER BY id DESC LIMIT 1"
    )
end

function DB.getLastSeries()
    return MySQL.single.await('SELECT * FROM srv1_drag_series ORDER BY id DESC LIMIT 1')
end

function DB.listSeries(limit)
    return MySQL.query.await(
        'SELECT * FROM srv1_drag_series ORDER BY id DESC LIMIT ?',
        { limit or 10 }
    )
end

function DB.finishSeries(id)
    return MySQL.update.await(
        "UPDATE srv1_drag_series SET status = 'finished', finished_at = NOW() WHERE id = ?",
        { id }
    )
end

function DB.nextStageNo(seriesId)
    return MySQL.scalar.await(
        'SELECT COALESCE(MAX(stage_no), 0) + 1 FROM srv1_drag_events WHERE series_id = ?',
        { seriesId }
    )
end

function DB.seriesStages(seriesId)
    return MySQL.query.await([[
        SELECT id, stage_no, status, created_at
        FROM srv1_drag_events
        WHERE series_id = ?
        ORDER BY stage_no ASC
    ]], { seriesId })
end

function DB.seriesStandings(seriesId, limit)
    return MySQL.query.await([[
        SELECT p.citizenid,
               COALESCE(MAX(e.name), p.citizenid) AS name,
               SUM(p.points) AS points,
               COUNT(DISTINCT p.event_id) AS events
        FROM srv1_drag_points p
        JOIN srv1_drag_events ev ON ev.id = p.event_id
        LEFT JOIN srv1_drag_entries e ON e.citizenid = p.citizenid AND e.event_id = p.event_id
        WHERE ev.series_id = ?
        GROUP BY p.citizenid
        ORDER BY points DESC
        LIMIT ?
    ]], { seriesId, limit or 20 })
end

-- ---------------------------------------------------------------- telemetria

function DB.saveTrace(runId, eventId, entryId, lane, trace)
    local ok, data = pcall(function() return json.encode(trace) end)
    if not ok or not data then return nil end

    return MySQL.insert.await([[
        INSERT INTO srv1_drag_traces (run_id, event_id, entry_id, lane, samples, data)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], { runId, eventId, entryId, lane, #trace, data })
end

function DB.getTraces(runId)
    return MySQL.query.await(
        'SELECT lane, entry_id, samples, data FROM srv1_drag_traces WHERE run_id = ?',
        { runId }
    )
end

function DB.getRun(id)
    return MySQL.single.await('SELECT * FROM srv1_drag_runs WHERE id = ?', { id })
end

function DB.getEntry(id)
    return MySQL.single.await('SELECT * FROM srv1_drag_entries WHERE id = ?', { id })
end

function DB.lastRunForCitizen(citizenid)
    return MySQL.single.await([[
        SELECT r.* FROM srv1_drag_runs r
        JOIN srv1_drag_entries e ON (e.id = r.entry_a OR e.id = r.entry_b)
        WHERE e.citizenid = ? AND r.status = 'finished'
        ORDER BY r.id DESC LIMIT 1
    ]], { citizenid })
end

function DB.recentRunsForCitizen(citizenid, limit)
    return MySQL.query.await([[
        SELECT r.id, r.event_id, r.round_no, r.bracket, r.entry_a, r.entry_b,
               r.winner, r.et_a, r.et_b, r.rt_a, r.rt_b, r.trap_a, r.trap_b,
               r.status, r.finished_at
        FROM srv1_drag_runs r
        JOIN srv1_drag_entries e ON (e.id = r.entry_a OR e.id = r.entry_b)
        WHERE e.citizenid = ? AND r.status = 'finished'
        ORDER BY r.id DESC LIMIT ?
    ]], { citizenid, limit or 10 })
end

function DB.recentRuns(limit)
    return MySQL.query.await([[
        SELECT id, event_id, round_no, bracket, entry_a, entry_b, winner,
               et_a, et_b, rt_a, rt_b, trap_a, trap_b, status, finished_at
        FROM srv1_drag_runs
        WHERE status = 'finished'
        ORDER BY id DESC LIMIT ?
    ]], { limit or 10 })
end

-- ---------------------------------------------------------------- aposta de carro

function DB.wagerForRun(runId)
    return MySQL.single.await('SELECT * FROM srv1_car_wagers WHERE run_id = ?', { runId })
end

function DB.createWager(runId, eventId, entryA, entryB, side, plate)
    local plateA = side == 'a' and plate or nil
    local plateB = side == 'b' and plate or nil

    return MySQL.insert.await([[
        INSERT INTO srv1_car_wagers (run_id, event_id, entry_a, entry_b, plate_a, plate_b, status)
        VALUES (?, ?, ?, ?, ?, ?, 'pending')
    ]], { runId, eventId, entryA, entryB, plateA, plateB })
end

function DB.setWagerSide(runId, side, plate)
    local column = side == 'a' and 'plate_a' or 'plate_b'

    MySQL.update.await(
        ('UPDATE srv1_car_wagers SET %s = ? WHERE run_id = ?'):format(column),
        { plate, runId }
    )

    local wager = DB.wagerForRun(runId)
    if wager and wager.plate_a and wager.plate_b and wager.status == 'pending' then
        MySQL.update.await(
            "UPDATE srv1_car_wagers SET status = 'ready' WHERE run_id = ?",
            { runId }
        )
        wager.status = 'ready'
    end

    return wager
end

function DB.markWager(runId, status, winnerPlate)
    return MySQL.update.await([[
        UPDATE srv1_car_wagers
        SET status = ?, winner_plate = ?, settled_at = NOW()
        WHERE run_id = ?
    ]], { status, winnerPlate, runId })
end
