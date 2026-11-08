-- client/dyno.lua — sessao de dinamometro (animacao + overlay).

local function notify(text, kind)
    lib.notify({ title = 'Oficina', description = text, type = kind or 'inform', duration = 7000 })
end

local function runDyno(shopId)
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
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

    local duration = 8000
    SendNUIMessage({
        type = 'dynoStart',
        hp = res.hp,
        rpm = res.rpm,
        cost = res.cost,
        duration = duration,
    })

    FreezeEntityPosition(veh, true)
    SetVehicleHandbrake(veh, true)
    SetVehicleEngineOn(veh, true, true, false)

    local started = GetGameTimer()
    while GetGameTimer() - started < duration do
        local t = (GetGameTimer() - started) / duration
        local rpm = 1000 + math.sin(t * math.pi) * 6500
        SetVehicleCurrentRpm(veh, rpm / 8000.0)
        Wait(50)
    end

    SetVehicleCurrentRpm(veh, 0.2)
    SetVehicleHandbrake(veh, false)
    FreezeEntityPosition(veh, false)

    Wait(1400)
    SendNUIMessage({ type = 'dynoEnd' })
    notify(res.msg or 'dinamometro concluido', 'success')
end

RegisterNetEvent('srv1_oficina:dyno', function(shopId)
    CreateThread(function()
        runDyno(shopId)
    end)
end)
