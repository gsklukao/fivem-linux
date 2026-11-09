-- client/marker_interact.lua — marcador no chao + tecla E, reutilizavel.
--
-- Uso (qualquer arquivo do resource):
--   MarkerInteract.add('id', {
--       pos = vec3(x, y, z),
--       radius = 3.0,                    -- alcance do E (metros)
--       marker = { type = 1, scale = 1.6, color = { 0, 255, 120, 110 } },
--       label = '[E] Corrida de treino',
--       key = 38,                        -- controle (38 = E)
--       requireVehicle = true,
--       vehicleLabel = '[E] entre em um veiculo',
--       canUse = function() return true end,
--       onSelect = function() end,
--   })
--   MarkerInteract.remove('id') / MarkerInteract.clear()
--
-- Desenha so o que esta perto, mostra a ajuda do E e respeita pausa, morte e
-- painel aberto. Um loop unico para todos os marcadores (sem thread por ponto).

MarkerInteract = { items = {} }

local COOLDOWN_MS = 1200
local DRAW_DISTANCE = 60.0
local lastUsed = 0

function MarkerInteract.add(id, cfg)
    if type(id) ~= 'string' or type(cfg) ~= 'table' then return false end
    if type(cfg.pos) ~= 'vector3' then return false end

    MarkerInteract.items[id] = {
        id = id,
        pos = cfg.pos,
        radius = tonumber(cfg.radius) or 3.0,
        marker = cfg.marker or { type = 1, scale = 1.5, color = { 255, 255, 255, 90 } },
        label = cfg.label or '[E] Interagir',
        vehicleLabel = cfg.vehicleLabel,
        key = tonumber(cfg.key) or 38,
        requireVehicle = cfg.requireVehicle == true,
        canUse = cfg.canUse,
        onSelect = cfg.onSelect,
    }
    return true
end

function MarkerInteract.remove(id)
    MarkerInteract.items[id] = nil
end

function MarkerInteract.clear()
    MarkerInteract.items = {}
end

function MarkerInteract.get(id)
    return MarkerInteract.items[id]
end

local function blocked()
    if IsPauseMenuActive() then return true end
    if IsEntityDead(PlayerPedId()) then return true end
    if type(isArrancadaPanelOpen) == 'function' and isArrancadaPanelOpen() then return true end
    return false
end

local function helpText(label)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function draw(item)
    local m = item.marker or {}
    local c = m.color or { 255, 255, 255, 90 }
    local scale = m.scale or 1.5

    DrawMarker(
        m.type or 1,
        item.pos.x, item.pos.y, item.pos.z - 0.95,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        scale, scale, 0.5,
        c[1] or 255, c[2] or 255, c[3] or 255, c[4] or 90,
        false, true, 2, false, nil, nil, false
    )
end

CreateThread(function()
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local inVehicle = GetVehiclePedIsIn(ped, false) ~= 0
        local pressed = false

        for _, item in pairs(MarkerInteract.items) do
            local dist = #(pos - item.pos)
            if dist <= DRAW_DISTANCE then
                sleep = 0
                draw(item)

                if dist <= item.radius then
                    local usable = true
                    if item.requireVehicle and not inVehicle then usable = false end
                    if usable and type(item.canUse) == 'function' then
                        local ok, res = pcall(item.canUse)
                        usable = ok and res ~= false
                    end

                    helpText(usable and item.label or (item.vehicleLabel or item.label))

                    if usable and not pressed and not blocked()
                        and IsControlJustPressed(0, item.key)
                        and (GetGameTimer() - lastUsed) > COOLDOWN_MS then

                        pressed = true
                        lastUsed = GetGameTimer()

                        if type(item.onSelect) == 'function' then
                            local ok, err = pcall(item.onSelect, item)
                            if not ok then
                                print(('[srv1_arrancada] marker %s: %s'):format(item.id, err))
                            end
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)
