-- server/main.lua — permissão, callbacks do painel e broadcast do estado.

RacewarsState.load()

local function isAdmin(source)
    if source == 0 then return true end
    local ace = Racewars.defaults.adminAce
    return IsPlayerAceAllowed(source, ace) or IsPlayerAceAllowed(source, 'admin')
end

local function stateOf()
    return RacewarsState.get()
end

lib.callback.register('srv1_racewars:open', function(source)
    if not isAdmin(source) then
        return { ok = false, msg = 'Sem permissao (ACE ' .. Racewars.defaults.adminAce .. ').' }
    end
    return { ok = true, state = stateOf() }
end)

lib.callback.register('srv1_racewars:mutate', function(source, mutation)
    if not isAdmin(source) then
        return { ok = false, msg = 'Sem permissao.' }
    end

    local ok, err = RacewarsState.apply(mutation)
    if not ok then
        return { ok = false, msg = err or 'falha ao salvar', state = stateOf() }
    end

    TriggerClientEvent('srv1_racewars:state', -1, stateOf())
    return { ok = true, state = stateOf() }
end)

-- O cliente pede o estado ao iniciar (inclui removidos/overrides/blips/textos).
RegisterNetEvent('srv1_racewars:requestState', function()
    TriggerClientEvent('srv1_racewars:state', source, stateOf())
end)

exports('getState', stateOf)
exports('getVenue', function() return Racewars.venue end)

AddEventHandler('onResourceStart', function(name)
    if name ~= GetCurrentResourceName() then return end
    print(('[srv1_arrancada/map] %d props, %d peds, %d veiculos, %d carros permitidos')
        :format(Racewars.count or 0, Racewars.pedCount or 0, Racewars.vehicleCount or 0, Cars.count or 0))
end)
