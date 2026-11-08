-- client/npc.lua — NPCs locais de operação (bilheteria, apostas, caixa, vistoria).
-- O NPC é só interface: toda ação é validada no servidor.

local spawned = {}

local function notify(text, kind)
    lib.notify({
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = 6500,
    })
end

local function vehicleLabel()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then return 'a pe' end

    local model = GetEntityModel(veh)
    local label = GetLabelText(GetDisplayNameFromVehicleModel(model))
    if not label or label == 'NULL' or label == '' then return ('modelo %s'):format(model) end
    return label
end

local function pointOf(cfg)
    local ok, p = pcall(function()
        return exports.srv1_arrancada_maps:getPoint(cfg.track, cfg.d, cfg.l)
    end)
    if not ok or not p then return nil end
    return p
end

local function headingOf(cfg)
    local ok, rot = pcall(function()
        return exports.srv1_arrancada_maps:getRotation(cfg.track)
    end)
    if not ok or not rot then rot = 0.0 end
    return (rot + (cfg.face or 0.0)) % 360.0
end

-- ---------------------------------------------------------------- menus

local function placeBet(state, lane)
    local input = lib.inputDialog(('Aposta — faixa %s'):format(lane:upper()), {
        {
            type = 'number',
            label = ('Valor (R$ %d a %d)'):format(state.min, state.max),
            default = math.min(500, state.max),
            min = state.min,
            max = state.max,
            required = true,
        },
    })
    if not input then return end

    local res = lib.callback.await('srv1_arrancada:placeBet', false, lane, input[1])
    notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
end

local function openBets()
    local state = lib.callback.await('srv1_arrancada:betState', false)
    if not state then
        notify('Sem bateria 1x1 aberta para apostar.', 'warning')
        return
    end
    if state.closed then
        notify('Apostas fechadas: a bateria ja esta no verde.', 'warning')
        return
    end

    local options = {
        {
            title = ('Faixa A — %s'):format(state.a),
            description = ('pool: R$ %d'):format(state.pool.a or 0),
            icon = 'fa-flag',
            onSelect = function() placeBet(state, 'a') end,
        },
        {
            title = ('Faixa B — %s'):format(state.b),
            description = ('pool: R$ %d'):format(state.pool.b or 0),
            icon = 'fa-flag-checkered',
            onSelect = function() placeBet(state, 'b') end,
        },
    }

    if state.mine then
        options[#options + 1] = {
            title = 'Sua aposta',
            description = ('R$ %d na faixa %s (%s)'):format(
                state.mine.amount, state.mine.lane:upper(), state.mine.status
            ),
            icon = 'fa-receipt',
            readOnly = true,
        }
    end

    options[#options + 1] = {
        title = 'Regras',
        description = ('min R$ %d · max R$ %d · taxa %d%%'):format(
            state.min, state.max, math.floor(Arrancada.bets.rake * 100)
        ),
        icon = 'fa-circle-info',
        readOnly = true,
    }

    lib.registerContext({ id = 'arr_bets', title = 'Apostas', options = options })
    lib.showContext('arr_bets')
end

local function openCashier()
    local res = lib.callback.await('srv1_arrancada:claim', false)
    notify(res and res.msg or 'nada a receber', res and res.ok and 'success' or 'warning')
end

local function inspect()
    local state = lib.callback.await('srv1_arrancada:state', false)
    notify(('Veiculo: %s | evento: %s | classe: %s'):format(
        vehicleLabel(),
        state and state.status or 'sem evento',
        state and state.class or '-'
    ))
end

-- ---------------------------------------------------------------- spawn

local function addOptions(ped, cfg)
    local options = {}

    if cfg.role == 'ticket' then
        options[1] = {
            name = 'arr_ticket_' .. cfg.id,
            label = ('Bilheteria — %s'):format(cfg.label),
            icon = 'fa-ticket',
            onSelect = function() TriggerEvent('srv1_arrancada:menu') end,
        }
    elseif cfg.role == 'bookie' then
        options[1] = {
            name = 'arr_bookie_' .. cfg.id,
            label = 'Apostar na bateria',
            icon = 'fa-coins',
            onSelect = function() CreateThread(openBets) end,
        }
    elseif cfg.role == 'cashier' then
        options[1] = {
            name = 'arr_cash_' .. cfg.id,
            label = 'Receber premio',
            icon = 'fa-money-bill',
            onSelect = function() CreateThread(openCashier) end,
        }
    elseif cfg.role == 'inspector' then
        options[1] = {
            name = 'arr_insp_' .. cfg.id,
            label = 'Vistoria',
            icon = 'fa-clipboard-check',
            onSelect = function() CreateThread(inspect) end,
        }
    end

    if #options == 0 then return false end

    ox_target:addLocalEntity(ped, options)
    return true
end

local function spawn(cfg, p)
    local hash = joaat(cfg.model)
    if not IsModelValid(hash) then
        print(('[srv1_arrancada] modelo de NPC invalido: %s'):format(cfg.model))
        return
    end

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return end

    local ped = CreatePed(4, hash, p.x, p.y, p.z, headingOf(cfg), false, true)
    SetModelAsNoLongerNeeded(hash)
    if not ped or ped == 0 then return end

    SetEntityAsMissionEntity(ped, true, true)
    PlaceObjectOnGroundProperly(ped)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    if not addOptions(ped, cfg) then
        DeleteEntity(ped)
        return
    end

    spawned[cfg.id] = { ped = ped, cfg = cfg }
end

local function despawn(id)
    local entry = spawned[id]
    if not entry then return end

    if DoesEntityExist(entry.ped) then
        pcall(function() ox_target:removeLocalEntity(entry.ped) end)
        DeleteEntity(entry.ped)
    end

    spawned[id] = nil
end

CreateThread(function()
    Wait(3000)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Arrancada.npcs or {}) do
            local p = pointOf(cfg)
            if p then
                local dist = #(pos - vec3(p.x, p.y, p.z))

                if dist < 220.0 and not spawned[cfg.id] then
                    spawn(cfg, p)
                elseif dist > 340.0 and spawned[cfg.id] then
                    despawn(cfg.id)
                end
            end
        end

        Wait(4000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawn(id) end
end)
