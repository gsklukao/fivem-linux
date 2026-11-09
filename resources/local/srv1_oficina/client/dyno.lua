-- client/dyno.lua — sessao de dinamometro (animacao, audio, camera e overlay).
--
-- Regras: o servidor decide o resultado (hp/pico/curva); o client so desenha e
-- aplica o RPM no veiculo. A mesma curva de RPM existe em web/app.js
-- (dynoRpmAt) para o ponteiro/anuncio ficar casado com o som do motor.

local function notify(text, kind)
    lib.notify({ title = 'Oficina', description = text, type = kind or 'inform', duration = 7000 })
end

-- RPM em funcao do progresso: varredura de subida (smoothstep) ate 82% do
-- tempo, depois limitador batendo no pico. Mudou aqui, muda em web/app.js.
local function rpmAt(t, peak, maxRpm)
    local top = math.min(peak * 1.02, maxRpm)

    if t < 0.82 then
        local x = t / 0.82
        local e = x * x * (3.0 - 2.0 * x)
        return 1000.0 + (top - 1000.0) * e
    end

    local bob = math.sin((t - 0.82) * 62.0)
    return math.min(peak * 1.03, maxRpm) - 150.0 + bob * 110.0
end

local function startCam(veh)
    local ok, cam = pcall(function()
        local cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        if not cam or cam == 0 then return nil end

        local pos = GetOffsetFromEntityInWorldCoords(veh, -1.6, -5.2, 1.4)
        local look = GetOffsetFromEntityInWorldCoords(veh, 0.0, -0.4, 0.7)

        SetCamCoord(cam, pos.x, pos.y, pos.z)
        PointCamAtCoord(cam, look.x, look.y, look.z)
        SetCamFov(cam, 42.0)
        SetCamActive(cam, true)
        RenderScriptCams(true, false, 500, true, true)

        return cam
    end)

    if not ok then return nil end
    return cam
end

local function stopCam(cam)
    pcall(function()
        RenderScriptCams(false, false, 600, true, false)
        if cam and cam ~= 0 then DestroyCam(cam, false) end
    end)
end

local function sway(cam, veh, elapsed)
    if not cam or cam == 0 then return end

    pcall(function()
        local offset = math.sin(elapsed / 900.0) * 0.35
        local pos = GetOffsetFromEntityInWorldCoords(veh, -1.6 + offset, -5.2, 1.4)
        SetCamCoord(cam, pos.x, pos.y, pos.z)
    end)
end

local function runDyno(shopId)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        notify('Entre no carro para rodar o dinamometro.', 'error')
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    local res = lib.callback.await('srv1_oficina:dynoStart', false, plate, shopId)
    if not res or res.ok == false then
        notify((res and res.msg) or 'falha ao iniciar o dinamometro', 'error')
        return
    end

    local duration = math.max(1500, tonumber(res.duration) or 8000)
    local peak = tonumber(res.rpm) or 4250
    local maxRpm = tonumber(res.maxRpm) or 8000

    SendNUIMessage({
        type = 'dynoStart',
        hp = res.hp,
        rpm = peak,
        maxRpm = maxRpm,
        cost = res.cost,
        prevHp = res.prevHp,
        curve = res.curve,
        duration = duration,
        volume = (Oficina.dyno and Oficina.dyno.volume) or 0.55,
    })

    FreezeEntityPosition(veh, true)
    SetVehicleHandbrake(veh, true)
    SetVehicleEngineOn(veh, true, true, false)

    local cam = startCam(veh)
    local started = GetGameTimer()
    local limiter = false

    while true do
        local elapsed = GetGameTimer() - started
        local t = elapsed / duration

        if t >= 1.0 then break end

        SetVehicleCurrentRpm(veh, math.min(1.0, rpmAt(t, peak, maxRpm) / 8000.0))

        if not limiter and t >= 0.82 then
            limiter = true
            pcall(function() ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.18) end)
        end

        sway(cam, veh, elapsed)
        Wait(0)
    end

    SetVehicleCurrentRpm(veh, 0.18)
    stopCam(cam)
    SetVehicleHandbrake(veh, false)
    FreezeEntityPosition(veh, false)

    SendNUIMessage({
        type = 'dynoEnd',
        hp = res.hp,
        rpm = peak,
        cost = res.cost,
        prevHp = res.prevHp,
    })

    notify(res.msg or 'dinamometro concluido', 'success')
end

RegisterNetEvent('srv1_oficina:dyno', function(shopId)
    CreateThread(function()
        runDyno(shopId)
    end)
end)
