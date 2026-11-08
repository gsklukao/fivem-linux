-- server/double.lua — chave de dupla eliminação (WB/LB + grande final com reset).
-- Estado em memória (ev.double); as baterias ficam no banco com bracket 'wb'/'lb'/'gf'.
-- A primeira derrota manda para a LB; a segunda elimina. Quem venceu a WB precisa perder
-- duas vezes na final para perder o título.

Double = {}

local function removeEntry(list, entry)
    if not entry then return end
    for i = #list, 1, -1 do
        if list[i].id == entry.id then table.remove(list, i) end
    end
end

local function addUnique(list, entry)
    if not entry then return end
    for _, e in ipairs(list) do
        if e.id == entry.id then return end
    end
    list[#list + 1] = entry
end

local function batchDone(ev, st)
    for id in pairs(st.batch) do
        local run = ev.runs[id]
        if run and run.status ~= 'finished' then return false end
    end
    return true
end

function Double.createRun(ev, a, b, bracket, roundNo, isReset)
    local id = DB.createRun(ev.id, roundNo, a and a.id or nil, b and b.id or nil, bracket, isReset)
    if not id then return nil end

    local run = {
        id = tonumber(id),
        event_id = ev.id,
        round_no = roundNo,
        entry_a = a and a.id or nil,
        entry_b = b and b.id or nil,
        status = 'scheduled',
        bracket = bracket,
        is_reset = isReset and 1 or 0,
    }
    ev.runs[run.id] = run
    return run
end

local function schedule(ev, st, list, bracket, roundNo)
    local copy = {}
    for _, entry in ipairs(list) do copy[#copy + 1] = entry end
    if #copy < 2 then return false end

    Bracket.shuffle(copy)
    if #copy % 2 == 1 then table.remove(copy) end

    for _, pair in ipairs(Bracket.pair(copy)) do
        local run = Double.createRun(ev, pair.a, pair.b, bracket, roundNo, false)
        if run then st.batch[run.id] = true end
    end

    return true
end

function Double.next(ev, depth)
    depth = depth or 0
    if depth > 12 then
        print('[srv1_arrancada] double: profundidade demais na chave; abortando rodada')
        return
    end

    local st = ev.double
    if not st or st.stage == 'done' then return end

    st.batch = {}

    local function go(stage)
        st.stage = stage
        return Double.next(ev, depth + 1)
    end

    if st.stage == 'wb' then
        if #st.wb >= 2 then
            st.round = st.round + 1
            if schedule(ev, st, st.wb, 'wb', st.round) then return end
        end
        if #st.wb == 1 and #st.lb == 0 then return Double.finish(ev, st.wb[1]) end
        return go((#st.wb == 1 and #st.lb >= 1) and 'gf' or 'lb')
    elseif st.stage == 'lb' then
        if #st.lb >= 2 then
            st.round = st.round + 1
            if schedule(ev, st, st.lb, 'lb', st.round) then return end
        end
        if #st.wb >= 2 then return go('wb') end
        if #st.wb == 1 and #st.lb >= 1 then return go('gf') end
        if #st.wb == 1 and #st.lb == 0 then return Double.finish(ev, st.wb[1]) end
        if #st.wb == 0 and #st.lb >= 1 then return Double.finish(ev, st.lb[1]) end
        return
    elseif st.stage == 'gf' then
        local a, b = st.wb[1], st.lb[1]
        if not a or not b then return Double.finish(ev, a or b) end

        st.round = st.round + 1
        local run = Double.createRun(
            ev, a, b,
            st.gfReset and 'gf_reset' or 'gf',
            st.round,
            st.gfReset
        )
        if run then st.batch[run.id] = true end
        return
    end
end

function Double.init(ev, entries, onFinish)
    local st = {
        stage = 'wb',
        round = 0,
        wb = {},
        lb = {},
        losses = {},
        batch = {},
        gfReset = false,
        onFinish = onFinish,
    }

    for _, entry in ipairs(entries) do
        st.wb[#st.wb + 1] = entry
        st.losses[entry.id] = 0
    end

    ev.double = st
    Double.next(ev)
end

function Double.finish(ev, champion)
    local st = ev.double
    if not st or st.stage == 'done' then return end

    st.stage = 'done'
    if st.onFinish then st.onFinish(champion) end
end

function Double.onRunDone(ev, run, result)
    local st = ev.double
    if not st or st.stage == 'done' then return end

    local entryA = run.entry_a and ev.entries[tonumber(run.entry_a)]
    local entryB = run.entry_b and ev.entries[tonumber(run.entry_b)]

    local winner = result.winner == 'a' and entryA or (result.winner == 'b' and entryB or nil)
    if not winner then winner = entryA or entryB end
    if not winner then return end

    local loser = (winner == entryA) and entryB or entryA
    local bracket = run.bracket or 'wb'

    if bracket == 'gf' then
        if winner == st.wb[1] then return Double.finish(ev, winner) end
        if not st.gfReset then
            st.gfReset = true
            st.stage = 'gf'
            return Double.next(ev)
        end
        return Double.finish(ev, winner)
    elseif bracket == 'gf_reset' then
        return Double.finish(ev, winner)
    end

    if bracket == 'wb' then
        if loser then
            st.losses[loser.id] = (st.losses[loser.id] or 0) + 1
            removeEntry(st.wb, loser)
            addUnique(st.lb, loser)
        end
        addUnique(st.wb, winner)
    else
        if loser then
            st.losses[loser.id] = (st.losses[loser.id] or 0) + 1
            removeEntry(st.lb, loser)
        end
        addUnique(st.lb, winner)
    end

    if batchDone(ev, st) then
        if bracket == 'wb' then
            st.stage = 'lb'
        else
            st.stage = (#st.wb >= 2) and 'wb' or (#st.lb >= 2) and 'lb' or 'gf'
        end
        Double.next(ev)
    end
end
