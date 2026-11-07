-- ============================================================
--  srv1_seatbelt — client
--
--  Cinto simples: B alterna LocalPlayer.state.seatbelt, o HUD
--  desenha o icone e, sem cinto, uma batida forte ejeta o ped.
--  Nao existe servidor: o estado e local do jogador.
-- ============================================================

local belt = false

local function getVehicle()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return nil end
    return GetVehiclePedIsIn(ped, false)
end

local function notify(message, kind)
    if not Config.notify then return end

    if GetResourceState('qbx_core') == 'started' then
        local qbxKind = kind == 'error' and 'error' or (kind == 'success' and 'success' or 'primary')
        local ok = pcall(function() exports.qbx_core:Notify(message, qbxKind) end)
        if ok then return end
    end

    if GetResourceState('ox_lib') == 'started' then
        pcall(function()
            lib.notify({
                title = 'Cinto',
                description = message,
                type = kind == 'error' and 'error' or (kind == 'success' and 'success' or 'inform'),
            })
        end)
    end
end

local function setBelt(on, silent)
    belt = on and true or false
    LocalPlayer.state:set('seatbelt', belt, false)

    if silent then return end

    if belt then
        notify('Cinto afivelado.', 'success')
    else
        notify('Cinto solto.', 'inform')
    end

    PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
end

local function toggle()
    if not getVehicle() then
        notify('Entre em um veiculo para usar o cinto.', 'inform')
        return
    end
    setBelt(not belt)
end

-- ------------------------------------------------------- saida
-- Saiu do carro: o cinto cai sozinho para nao ficar "preso" no HUD.
CreateThread(function()
    while true do
        Wait(500)
        if belt and not getVehicle() then
            setBelt(false, true)
        end
    end
end)

-- ------------------------------------------------------ batida
-- Sem cinto, perda brusca de velocidade = ejecao + dano leve.
-- O `last` acompanha mesmo com cinto para nao ejetar ao desafivelar.
local function eject(veh)
    local ped = PlayerPedId()
    local health = GetEntityHealth(ped)

    setBelt(false, true)
    TaskLeaveVehicle(ped, veh, 4160)

    CreateThread(function()
        Wait(180)
        if not DoesEntityExist(ped) then return end

        SetPedToRagdoll(ped, 4000, 4000, 0, true, true, false)

        local damage = math.random(Config.crash.minDamage, Config.crash.maxDamage)
        SetEntityHealth(ped, math.max(1, health - damage))
    end)

    notify('Sem cinto: voce foi arremessado na batida.', 'error')
end

CreateThread(function()
    local last = 0

    while true do
        Wait(Config.crash.windowMs)

        local veh = getVehicle()
        if not veh then
            last = 0
        else
            local speed = GetEntitySpeed(veh)

            if Config.crash.enabled
                and not belt
                and last >= Config.crash.minSpeed
                and (last - speed) >= Config.crash.drop
            then
                eject(veh)
            end

            last = speed
        end
    end
end)

-- ------------------------------------------------------ teclas
lib.addKeybind({
    name = 'srv1_seatbelt_toggle',
    description = 'Afivelar/desafivelar o cinto',
    defaultKey = Config.key,
    onPressed = toggle,
})

RegisterCommand(Config.command, toggle, false)

-- qbx_radialmenu chama este export ao trocar de assento; sem ele
-- o resource vizinho estoura "No such export HasHarness".
exports('HasHarness', function() return false end)
exports('IsBelted', function() return belt end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    LocalPlayer.state:set('seatbelt', false, false)
end)
