-- client/panel.lua — ponte NUI do painel da oficina.

local isOpen = false
local currentPlate = nil

RegisterNetEvent('srv1_oficina:open', function(plate)
    currentPlate = plate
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

RegisterNUICallback('load', function(data, cb)
    local plate = (data and data.plate) or currentPlate
    local res = lib.callback.await('srv1_oficina:data', false, plate)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('setInjection', function(data, cb)
    local plate = (data and data.plate) or currentPlate
    local res = lib.callback.await('srv1_oficina:setInjection', false, plate, data and data.map)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocus(false, false) end
end)
