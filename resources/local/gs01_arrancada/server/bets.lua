-- server/bets.lua — apostas com escrow. O dinheiro sai na hora da aposta e volta
-- só na liquidação (ou no estorno). Nada de saldo confiado ao cliente.

Bets = {}

local function rules()
    return Arrancada.bets
end

local function charinfo(player)
    local ci = player.PlayerData.charinfo or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or '')
    name = name:gsub('^%s+', ''):gsub('%s+$', '')
    if name == '' then name = 'piloto' end
    return player.PlayerData.citizenid, name
end

-- Paga em espécie se o cidadão estiver online; devolve false se não estiver.
local function addCash(citizenid, amount, reason)
    if amount <= 0 then return false end

    local ok, player = pcall(function()
        return exports.qbx_core:GetPlayerByCitizenId(citizenid)
    end)
    if not ok or not player then return false end

    local paid = pcall(function()
        player.Functions.AddMoney('cash', amount, reason)
    end)
    return paid
end

function Bets.place(src, ev, run, lane, amount)
    if not rules().enabled then return false, 'apostas desativadas' end
    if not ev or ev.status ~= 'running' then return false, 'evento nao esta em andamento' end
    if Timing.isActive() then return false, 'apostas fechadas no verde' end
    if not run or run.status ~= 'scheduled' then return false, 'bateria nao esta aberta' end
    if not run.entry_b then return false, 'bateria sem adversario' end
    if lane ~= 'a' and lane ~= 'b' then return false, 'faixa invalida' end

    amount = tonumber(amount)
    if not amount or amount ~= math.floor(amount) then return false, 'valor invalido' end
    if amount < rules().min or amount > rules().max then
        return false, ('aposta entre R$ %d e R$ %d'):format(rules().min, rules().max)
    end

    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false, 'jogador invalido' end

    local citizenid, name = charinfo(player)
    local entryA = run.entry_a and ev.entries[tonumber(run.entry_a)]
    local entryB = run.entry_b and ev.entries[tonumber(run.entry_b)]

    if (entryA and entryA.citizenid == citizenid) or (entryB and entryB.citizenid == citizenid) then
        return false, 'piloto nao aposta na propria bateria'
    end

    if DB.betByCitizen(run.id, citizenid) then
        return false, 'voce ja apostou nesta bateria'
    end

    local paid, cashPaid, bankPaid, missing = Pay.charge(player, amount, 'arrancada-aposta')
    if not paid then
        return false, ('saldo insuficiente: faltam R$ %d (dinheiro + banco)'):format(missing)
    end

    local id = DB.addBet(ev.id, run.id, citizenid, name, lane, amount, 2.00, cashPaid, bankPaid)
    if not id then
        Pay.refund(player, cashPaid, bankPaid, 'estorno-aposta')
        return false, 'falha ao registrar a aposta'
    end

    return true, ('aposta de R$ %d na faixa %s (%s)'):format(
        amount, lane:upper(), Pay.describe(cashPaid, bankPaid))
end

-- Devolve o escrow na mesma fonte em que foi pago. Se o cidadao estiver
-- offline, devolve false e a aposta fica em status 'claim' (caixa do NPC).
local function refundBet(citizenid, bet, reason)
    local cash = tonumber(bet.cash_paid) or 0
    local bank = tonumber(bet.bank_paid) or 0

    if cash + bank <= 0 then cash = tonumber(bet.amount) or 0 end

    local ok, player = pcall(function()
        return exports.qbx_core:GetPlayerByCitizenId(citizenid)
    end)
    if not ok or not player then return false end

    local done = pcall(function()
        if bank > 0 then player.Functions.AddMoney('bank', bank, reason) end
        if cash > 0 then player.Functions.AddMoney('cash', cash, reason) end
    end)

    return done
end

function Bets.refund(runId)
    local pending = DB.pendingBets(runId) or {}

    for _, bet in ipairs(pending) do
        local amount = tonumber(bet.amount) or 0

        if refundBet(bet.citizenid, bet, 'estorno-aposta') then
            DB.markBet(bet.id, 'refunded', amount)
        else
            DB.markBet(bet.id, 'claim', amount)
        end
    end
end

function Bets.settle(runId, winnerLane)
    local pending = DB.pendingBets(runId) or {}
    if #pending == 0 then return end
    if not winnerLane then return Bets.refund(runId) end

    for _, bet in ipairs(pending) do
        local amount = tonumber(bet.amount) or 0

        if bet.lane == winnerLane then
            local payout = math.floor(amount * (tonumber(bet.odds) or 2.0) * (1.0 - rules().rake))
            local paid = addCash(bet.citizenid, payout, 'arrancada-premio')

            DB.markBet(bet.id, paid and 'won' or 'claim', payout)

            local winner = exports.qbx_core:GetPlayerByCitizenId(bet.citizenid)
            if winner then
                TriggerClientEvent('ox_lib:notify', winner.PlayerData.source, {
                    title = 'Aposta',
                    description = ('Voce ganhou R$ %d'):format(payout),
                    type = 'success',
                    duration = 9000,
                })
            end
        else
            DB.markBet(bet.id, 'lost', 0)
        end
    end
end

function Bets.claim(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false, 'jogador invalido', 0 end

    local citizenid = player.PlayerData.citizenid
    local rows = DB.claims(citizenid) or {}
    local prizes = DB.prizeClaims(citizenid) or {}
    if #rows == 0 and #prizes == 0 then return false, 'nada a receber', 0 end

    local total = 0
    for _, row in ipairs(rows) do
        total = total + (tonumber(row.payout) or 0)
    end
    for _, row in ipairs(prizes) do
        total = total + (tonumber(row.amount) or 0)
    end
    if total <= 0 then return false, 'nada a receber', 0 end

    player.Functions.AddMoney('cash', total, 'arrancada-caixa')
    for _, row in ipairs(rows) do
        DB.payClaim(row.id)
    end
    for _, row in ipairs(prizes) do
        DB.payPrizeClaim(row.id)
    end

    return true, ('R$ %d pagos no caixa'):format(total), total
end

function Bets.summary(runId)
    local pool = { a = 0, b = 0, count = 0 }

    for _, row in ipairs(DB.betPool(runId) or {}) do
        pool[row.lane] = tonumber(row.total) or 0
        pool.count = pool.count + (tonumber(row.n) or 0)
    end

    local list = {}
    for _, row in ipairs(DB.betList(runId) or {}) do
        list[#list + 1] = {
            name = row.name,
            lane = row.lane,
            amount = tonumber(row.amount),
            status = row.status,
            payout = tonumber(row.payout),
        }
    end

    return { runId = runId, pool = pool, list = list }
end
