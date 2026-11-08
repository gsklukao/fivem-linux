-- client/panel.lua — ponte NUI do painel da oficina.

local isOpen = false
local currentPlate = nil
local currentShop = 'lsia'

RegisterNetEvent('srv1_oficina:open', function(plate, shopId)
    currentPlate = plate
    currentShop = shopId or 'lsia'
    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'open', plate = plate })
end)

RegisterNUICallback('close', function(_, cb)
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'close' })
    cb({ ok = true })
end)

local function applyToVehicle(res)
    if not res or not res.ok or not res.apply then return false end

    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 then return false end

    SetVehicleModKit(veh, 0)
    SetVehicleMod(veh, 11, res.apply.engine or 0, false)
    SetVehicleMod(veh, 13, res.apply.transmission or 0, false)
    SetVehicleMod(veh, 12, res.apply.brakes or 0, false)
    SetVehicleMod(veh, 15, res.apply.suspension or 0, false)
    ToggleVehicleMod(veh, 18, (res.apply.turbo or 0) == 1)
    SetVehicleEnginePowerMultiplier(veh, res.apply.powerMultiplier or 1.0)

    return true
end

RegisterNUICallback('apply', function(_, cb)
    local res = lib.callback.await('srv1_oficina:apply', false, currentPlate, currentShop)

    if res and res.ok then
        local applied = applyToVehicle(res)
        if not applied then res = { ok = false, msg = 'Entre no veiculo para aplicar o build.' } end
    end

    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('load', function(data, cb)
    local plate = (data and data.plate) or currentPlate
    local res = lib.callback.await('srv1_oficina:data', false, plate, currentShop)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('shopBuy', function(_, cb)
    local res = lib.callback.await('srv1_oficina:shopBuy', false, currentShop, currentPlate)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('shopWithdraw', function(_, cb)
    local res = lib.callback.await('srv1_oficina:shopWithdraw', false, currentShop, currentPlate)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('repair', function(data, cb)
    local res = lib.callback.await('srv1_oficina:repair', false, currentPlate, data and data.part, currentShop)
    if res and res.ok then applyToVehicle(res) end
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('upgrade', function(data, cb)
    local res = lib.callback.await('srv1_oficina:upgrade', false, currentPlate, data and data.part, currentShop)
    if res and res.ok then applyToVehicle(res) end
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('setInjection', function(data, cb)
    local plate = (data and data.plate) or currentPlate
    local res = lib.callback.await('srv1_oficina:setInjection', false, plate, data and data.map, currentShop)

    if res and res.ok then applyToVehicle(res) end

    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocus(false, false) end
end)
