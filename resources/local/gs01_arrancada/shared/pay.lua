-- shared/pay.lua — pagamento unico da economia servidor-de-teste (server).
--
-- Regra do servidor: dinheiro na mao primeiro, banco completa o que faltar.
-- A soma dos dois e conferida ANTES de debitar qualquer coisa; nunca exige
-- item/cartao e nunca confia no cliente.
--
--   local ok, cash, bank, falta = Pay.charge(src, 500, 'oficina-reparo')
--   local ok, cash, bank = Pay.charge(player, 500, 'aposta')
--   Pay.refund(player, cash, bank, 'oficina-estorno')
--   local saldo = Pay.saldo(src)   --> { cash = , bank = , total = }

Pay = {}

local function resolve(target)
    if type(target) == 'table' and target.PlayerData then return target end
    return exports.qbx_core:GetPlayer(target)
end

function Pay.saldo(target)
    local player = resolve(target)
    if not player then return nil end

    local money = player.PlayerData.money or {}
    local cash = tonumber(money.cash) or 0
    local bank = tonumber(money.bank) or 0

    return { cash = cash, bank = bank, total = cash + bank }
end

---Cobra `amount` usando dinheiro na mao e completando no banco.
---@return boolean ok, number cashPago, number bankPago, number faltou
function Pay.charge(target, amount, reason, opts)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return true, 0, 0, 0 end

    local player = resolve(target)
    if not player then return false, 0, 0, amount end

    local saldo = Pay.saldo(player)
    if not saldo then return false, 0, 0, amount end

    local method = opts and opts.method or 'auto'
    local fromCash, fromBank = 0, amount

    if method == 'cash' then
        fromCash, fromBank = amount, 0
    elseif method == 'bank' then
        fromCash, fromBank = 0, amount
    else
        fromCash = math.min(saldo.cash, amount)
        fromBank = amount - fromCash
    end

    if saldo.total < amount then
        return false, 0, 0, amount - saldo.total
    end
    if fromCash > saldo.cash or fromBank > saldo.bank then
        return false, 0, 0, amount - saldo.total
    end

    if fromCash > 0 then
        if player.Functions.RemoveMoney('cash', fromCash, reason) == false then
            return false, 0, 0, amount
        end
    end

    if fromBank > 0 then
        if player.Functions.RemoveMoney('bank', fromBank, reason) == false then
            -- devolve o dinheiro ja debitado para nao cobrar pela metade
            if fromCash > 0 then
                player.Functions.AddMoney('cash', fromCash, reason .. '-estorno')
            end
            return false, 0, 0, amount
        end
    end

    return true, fromCash, fromBank, 0
end

---Estorna exatamente o que foi cobrado (usado quando a acao falha depois).
function Pay.refund(target, cash, bank, reason)
    local player = resolve(target)
    if not player then return false end

    if (tonumber(bank) or 0) > 0 then
        player.Functions.AddMoney('bank', math.floor(bank), reason or 'estorno')
    end
    if (tonumber(cash) or 0) > 0 then
        player.Functions.AddMoney('cash', math.floor(cash), reason or 'estorno')
    end

    return true
end

function Pay.describe(cash, bank)
    if (tonumber(bank) or 0) <= 0 then
        return ('R$ %d em dinheiro'):format(math.floor(tonumber(cash) or 0))
    end
    if (tonumber(cash) or 0) <= 0 then
        return ('R$ %d no banco'):format(math.floor(tonumber(bank) or 0))
    end
    return ('R$ %d em dinheiro + R$ %d do banco'):format(
        math.floor(tonumber(cash) or 0), math.floor(tonumber(bank) or 0))
end
