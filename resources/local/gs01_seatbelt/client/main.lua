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

    -- Som proprio (srv1_hud) quando ele esta no ar; senao o clique nativo.
    if GetResourceState('srv1_hud') == 'started' then
        TriggerEvent('srv1_hud:sound', belt and 'buckle_on' or 'buckle_off')
    else
        PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    end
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
-- Sem cinto, perda brusca de velocidade = ejecao + dano.
-- O `last` acompanha mesmo com cinto para nao ejetar ao desafivelar.
--
-- Atravessar o para-brisa e o caso "forte": quebra o vidro da frente, tira o
-- ped do carro, joga ele na direcao do movimento e aplica ragdoll. Nos dois
-- casos o dano e proporcional a velocidade (nunca mata com lethal = false).
local ejectBusy = false

local function damageFor(speed, cfg)
    local damage = math.floor(math.min(math.max(speed * cfg.damagePerMs, cfg.minDamage), cfg.maxDamage))
    return damage
end

---Sai pela porta (batida leve ou pepino desligado).
local function ejectThroughDoor(veh, speed)
    local ped = PlayerPedId()
    local health = GetEntityHealth(ped)

    TaskLeaveVehicle(ped, veh, 4160)

    CreateThread(function()
        Wait(180)
        if not DoesEntityExist(ped) then return end

        SetPedToRagdoll(ped, 4000, 4000, 0, true, true, false)

        local damage = math.random(Config.crash.minDamage, Config.crash.maxDamage)
        SetEntityHealth(ped, math.max(1, health - damage))
    end)
end

---Atravessa o para-brisa e voa na direcao do carro.
local function ejectThroughWindscreen(veh, speed)
    local ped = PlayerPedId()
    local cfg = Config.crash.windshield

    -- pontos calculados antes de sair: depois do TaskLeaveVehicle o carro ja
    -- pode ter andado/rotacionado.
    local fwd = GetEntityForwardVector(veh)
    local target = GetOffsetFromEntityInWorldCoords(veh, 0.0, 1.2, 0.35)
    local force = math.min(speed * cfg.force, cfg.maxForce)

    -- eWindowId: VEH_EXT_WINDSCREEN = 6
    SmashVehicleWindow(veh, 6)

    -- Sem colisao com o proprio carro, senao o ragdoll trava no teto/capo.
    SetEntityNoCollisionEntity(ped, veh, true)
    TaskLeaveVehicle(ped, veh, 4160)

    CreateThread(function()
        -- espera o jogo tirar o ped do veiculo (ou desiste em 600 ms)
        local deadline = GetGameTimer() + 600
        while DoesEntityExist(ped) and IsPedInAnyVehicle(ped, false) and GetGameTimer() < deadline do
            Wait(0)
        end

        if not DoesEntityExist(ped) then
            ejectBusy = false
            return
        end

        SetEntityCoordsNoOffset(ped, target.x, target.y, target.z, true, true, true)
        SetEntityVelocity(ped, fwd.x * force, fwd.y * force, fwd.z * force + cfg.lift)
        SetPedCanRagdoll(ped, true)
        SetPedToRagdoll(ped, 5500, 5500, 0, true, true, false)
        SetEntityNoCollisionEntity(ped, veh, false)

        -- devolve a colisao mesmo que o ragdoll atrase
        Wait(700)
        if DoesEntityExist(ped) then SetEntityNoCollisionEntity(ped, veh, false) end

        if speed >= 20.0 then
            ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.35)
        end

        if DoesEntityExist(ped) then
            local health = GetEntityHealth(ped)
            local after = health - damageFor(speed, cfg)
            if not cfg.lethal then after = math.max(1, after) end
            SetEntityHealth(ped, after)
        end

        Wait(2000)
        ejectBusy = false
    end)
end

local function eject(veh, speed)
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) or GetEntityHealth(ped) <= 0 then return end

    setBelt(false, true)

    local cfg = Config.crash.windshield
    if cfg.enabled and speed >= cfg.minSpeed then
        ejectThroughWindscreen(veh, speed)
        notify('Sem cinto: voce atravessou o para-brisa.', 'error')
    else
        ejectThroughDoor(veh, speed)
        notify('Sem cinto: voce foi arremessado na batida.', 'error')
    end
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

            if not ejectBusy
                and Config.crash.enabled
                and not belt
                and last >= Config.crash.minSpeed
                and (last - speed) >= Config.crash.drop
            then
                ejectBusy = true
                -- `last` = velocidade antes do impacto (define a forca)
                eject(veh, last)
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
