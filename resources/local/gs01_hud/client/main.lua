-- Thread unica do HUD: junta os modulos, compara com o ultimo envio
-- e manda UM SendNUIMessage por tick. Sem isso o NUI vira gargalo.

HUD = HUD or {}

local lastPayload = ''

local function isHidden()
    if not LocalPlayer.state.isLoggedIn then return true end
    if LocalPlayer.state.isDead then return true end
    if IsEntityDead(cache.ped) then return true end
    if IsPauseMenuActive() then return true end
    return false
end

local function build()
    return {
        hidden = isHidden(),
        status = Config.Status.enabled and HUD.status.read() or false,
        vehicle = Config.Vehicle.enabled and HUD.vehicle.read() or false,
        voice = Config.Voice.enabled and HUD.voice.read() or false,
        compass = Config.Compass.enabled and HUD.compass.read() or false,
    }
end

-- Dinheiro nativo do GTA (componentes 3, 4 e 13) some da tela todo frame.
-- O saldo continua no inventario/banco; aqui e so o canto do HUD.
CreateThread(function()
    while true do
        Wait(0)
        HideHudComponentThisFrame(3)
        HideHudComponentThisFrame(4)
        HideHudComponentThisFrame(13)
        DisplayCash(false)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    DisplayCash(true)
end)

CreateThread(function()
    Wait(1500)

    HUD.menu.push()

    while true do
        local inVehicle = cache.vehicle ~= nil
        Wait(inVehicle and Config.Tick.vehicle or Config.Tick.idle)

        -- Morreu/pausou com o menu aberto: fecha para a tela de morte
        -- (ou o pause) nao ficar com um painel por cima.
        if isHidden() then HUD.menu.close() end

        local ok, data = pcall(build)
        if ok then
            local encoded = json.encode(data)
            if encoded ~= lastPayload then
                lastPayload = encoded
                SendNUIMessage({ action = 'hud', data = data })
            end
        end
    end
end)
