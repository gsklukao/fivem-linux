-- client/npc.lua — NPCs locais de operação (bilheteria, apostas, caixa, vistoria).
-- O NPC é só interface: toda ação é validada no servidor.

local spawned = {}
local npcs = {}
local failed = {}

local function notify(text, kind)
    lib.notify({
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = 6500,
    })
end

-- Colisao do terreno precisa estar carregada antes de achar o chao. Sem isso
-- PlaceObjectOnGroundProperly falha e o NPC fica no z do config, flutuando.
local function groundAt(x, y, z)
    local found, gz = GetGroundZFor_3dCoord(x, y, z + 60.0, false)
    if found and gz and gz > -100.0 then return gz end
    return nil
end

local function waitCollision(x, y, z)
    RequestCollisionAtCoord(x, y, z)
    local deadline = GetGameTimer() + 2500
    while not HasCollisionLoadedAroundEntity(PlayerPedId()) and GetGameTimer() < deadline do
        Wait(50)
    end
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

-- O servidor resolve track/d/l para x/y/z e heading; o cliente só desenha.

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

    exports.ox_target:addLocalEntity(ped, options)
    return true
end

local function spawn(cfg)
    local hash = joaat(cfg.model)
    if not IsModelValid(hash) then
        print(('[srv1_arrancada] modelo de NPC invalido: %s'):format(cfg.model))
        failed[cfg.id] = GetGameTimer() + 60000
        return
    end

    local ground = groundAt(cfg.x, cfg.y, cfg.z)
    if not ground then
        -- sem colisao no ponto: tenta de novo mais tarde em vez de chutar o z
        failed[cfg.id] = GetGameTimer() + 20000
        return
    end

    waitCollision(cfg.x, cfg.y, ground)

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then
        failed[cfg.id] = GetGameTimer() + 20000
        return
    end

    local ped = CreatePed(4, hash, cfg.x, cfg.y, ground + 0.1, cfg.heading or 0.0, false, true)
    SetModelAsNoLongerNeeded(hash)
    if not ped or ped == 0 then
        failed[cfg.id] = GetGameTimer() + 60000
        return
    end

    SetEntityAsMissionEntity(ped, true, true)
    PlaceObjectOnGroundProperly(ped)
    SetEntityHeading(ped, cfg.heading or 0.0)

    -- Verificacao final: se o ped nao ficou no chao, descarta em vez de deixar
    -- flutuando. (Altura acima do chao e relativa ao proprio ponto.)
    local height = GetEntityHeightAboveGround(ped)
    local groundNow = groundAt(cfg.x, cfg.y, cfg.z)
    local pedZ = GetEntityCoords(ped).z

    if (height and height > 3.0) or (groundNow and math.abs(pedZ - groundNow) > 2.5) then
        local contact = GetEntityCoords(ped)
        SetEntityCoords(ped, cfg.x, cfg.y, (groundNow or ground) + 0.1, false, false, false, false)
        Wait(100)
        height = GetEntityHeightAboveGround(ped)
        if height and height > 3.0 then
            DeleteEntity(ped)
            failed[cfg.id] = GetGameTimer() + 60000
            print(('[srv1_arrancada] NPC %s descartado: nao encontrou o chao em %.1f, %.1f, %.1f (z %.1f)')
                :format(cfg.id, contact.x, contact.y, contact.z, pedZ))
            return
        end
    end

    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    addOptions(ped, cfg)
    spawned[cfg.id] = { ped = ped, cfg = cfg }
    failed[cfg.id] = nil
end

local function despawn(id)
    local entry = spawned[id]
    if not entry then return end

    if DoesEntityExist(entry.ped) then
        pcall(function() exports.ox_target:removeLocalEntity(entry.ped) end)
        DeleteEntity(entry.ped)
    end

    spawned[id] = nil
end

local function replaceList(list)
    if type(list) ~= 'table' then return end

    -- Presets do config desligados: so sobram NPCs que o staff criou/moveu
    -- (source 'added'/'override') e os que ele restaurou explicitamente.
    if not (Arrancada.presets and Arrancada.presets.npcs) then
        local kept = {}
        for _, npc in ipairs(list) do
            if npc.source ~= 'config' then kept[#kept + 1] = npc end
        end
        list = kept
    end

    npcs = list
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawn(id) end
end

RegisterNetEvent('srv1_arrancada:npcs', replaceList)

-- Pista recalibrada: as coordenadas dos NPCs de config mudam; pede a lista nova.
RegisterNetEvent('srv1_arrancada:calibrationChanged', function()
    CreateThread(function()
        Wait(200)
        replaceList(lib.callback.await('srv1_arrancada:npcList', false))
    end)
end)

CreateThread(function()
    Wait(2500)
    local list
    for _ = 1, 5 do
        list = lib.callback.await('srv1_arrancada:npcList', false)
        if type(list) == 'table' then break end
        Wait(1000)
    end
    replaceList(list)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(npcs) do
            local dist = #(pos - vec3(cfg.x, cfg.y, cfg.z))
            local retryAt = failed[cfg.id]
            if retryAt and GetGameTimer() < retryAt then
                dist = 9999.0
            end

            if dist < 80.0 and not spawned[cfg.id] then
                spawn(cfg)
            elseif dist > 120.0 and spawned[cfg.id] then
                despawn(cfg.id)
            end
        end

        Wait(2000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawn(id) end
end)
