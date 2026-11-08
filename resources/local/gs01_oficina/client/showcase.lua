-- client/showcase.lua — showroom 3D: camera orbitando o carro do jogador.

local showing = false

RegisterNetEvent('srv1_oficina:showcase', function()
    if showing then return end

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        lib.notify({ title = 'Oficina', description = 'Entre no carro para ver em 3D.', type = 'error' })
        TriggerEvent('srv1_oficina:showcaseDone')
        return
    end

    showing = true
    local coords = GetEntityCoords(veh)
    local cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)

    SetCamFov(cam, 42.0)
    RenderScriptCams(true, false, 0, true, true)
    DisplayHud(false)
    DisplayRadar(false)

    FreezeEntityPosition(veh, true)
    SetVehicleHandbrake(veh, true)

    local started = GetGameTimer()
    local duration = 8000

    while GetGameTimer() - started < duration do
        local t = (GetGameTimer() - started) / duration
        local angle = t * math.pi * 2.0

        SetCamCoord(
            cam,
            coords.x + math.cos(angle) * 5.5,
            coords.y + math.sin(angle) * 5.5,
            coords.z + 1.4
        )
        PointCamAtCoord(cam, coords.x, coords.y, coords.z + 0.7)

        if IsControlJustPressed(0, 322) then break end
        Wait(0)
    end

    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cam, false)

    DisplayHud(true)
    DisplayRadar(true)

    SetVehicleHandbrake(veh, false)
    FreezeEntityPosition(veh, false)

    showing = false
    TriggerEvent('srv1_oficina:showcaseDone')
end)
