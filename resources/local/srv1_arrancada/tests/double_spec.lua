-- tests/double_spec.lua — teste offline do motor de dupla eliminação.
-- Roda sem FiveM: lua tests/double_spec.lua
-- Verifica, para 2..16 inscritos, que sempre existe campeão e que nenhuma bateria
-- fica com faixa vazia, com número de baterias coerente (2N-2, ou 2N-1 com reset).

DB = {
    _id = 0,
    createRun = function(_, _, _, _, _, _)
        DB._id = DB._id + 1
        return DB._id
    end,
}

dofile('server/bracket.lua')
dofile('server/double.lua')

local function simulate(n, forceReset)
    DB._id = 0

    local ev = { id = 1, entries = {}, runs = {} }
    local list = {}

    for i = 1, n do
        ev.entries[i] = { id = i, name = 'P' .. i }
        list[i] = ev.entries[i]
    end

    local champion = nil
    Double.init(ev, list, function(c) champion = c end)

    local guard = 0
    while not champion and guard < 1000 do
        guard = guard + 1

        local run = nil
        for _, r in pairs(ev.runs) do
            if r.status == 'scheduled' then run = r break end
        end
        if not run then break end

        local a = ev.entries[run.entry_a]
        local b = ev.entries[run.entry_b]
        assert(a and b, 'bateria com faixa vazia')

        -- determinístico: menor id vence; no GF forçado, a LB vence
        local winner
        if forceReset and (run.bracket == 'gf' or run.bracket == 'gf_reset') then
            winner = 'b'
        else
            winner = (a.id < b.id) and 'a' or 'b'
        end
        run.status = 'finished'
        Double.onRunDone(ev, run, { winner = winner })
    end

    local count = 0
    for _ in pairs(ev.runs) do count = count + 1 end

    return champion, count, ev
end

local sizes = 0

for n = 2, 16 do
    local champion, count = simulate(n)

    assert(champion, ('n=%d ficou sem campeao'):format(n))
    assert(count >= (2 * n - 2), ('n=%d poucas baterias: %d'):format(n, count))
    assert(count <= (2 * n - 1), ('n=%d baterias demais: %d'):format(n, count))

    print(('n=%2d  campeao=%-4s  baterias=%2d'):format(n, champion.name, count))
    sizes = sizes + 1
end

-- Caminho com reset: a LB vence o GF, precisa de uma segunda final.
local champ, count = simulate(4, true)
assert(champ, 'reset: sem campeao')
assert(count == 7, ('reset: esperava 7 baterias, veio %d'):format(count))
print(('reset n=4  campeao=%s  baterias=%d'):format(champ.name, count))

print(('OK — %d tamanhos de chave'):format(sizes))
