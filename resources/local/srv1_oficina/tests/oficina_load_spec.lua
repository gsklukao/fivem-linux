-- tests/oficina_load_spec.lua — carrega os scripts do client da oficina com stubs.
-- Rodar: lua tests/oficina_load_spec.lua

CreateThread = function() end
RegisterNetEvent = function() end
RegisterNUICallback = function() end
AddEventHandler = function() end
TriggerEvent = function() end
RegisterCommand = function() end
SendNUIMessage = function() end
SetNuiFocus = function() end
vec3 = function(x, y, z) return { x = x, y = y, z = z } end
PlayerPedId = function() return 1 end
GetEntityCoords = function() return vec3(0, 0, 0) end
GetVehiclePedIsIn = function() return 0 end
GetVehicleNumberPlateText = function() return 'TESTE123' end
lib = {
    notify = function() end,
    callback = { await = function() end },
    showTextUI = function() end,
    hideTextUI = function() end,
}

dofile('config.lua')
dofile('client/main.lua')
dofile('client/panel.lua')
dofile('client/shop.lua')
dofile('client/dyno.lua')
dofile('client/props.lua')
dofile('client/showcase.lua')
dofile('client/office.lua')

print('OK — client da oficina carregado (main, panel, shop)')
