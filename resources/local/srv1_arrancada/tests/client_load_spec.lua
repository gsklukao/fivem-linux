-- tests/client_load_spec.lua — carrega os scripts de client com stubs de FiveM.
-- Não executa threads; só pega erro de topo (global faltando, sintaxe/registro).
-- Rodar: lua tests/client_load_spec.lua

CreateThread = function() end
RegisterNetEvent = function() end
RegisterNUICallback = function() end
AddEventHandler = function() end
TriggerEvent = function() end
RegisterCommand = function() end
SendNUIMessage = function() end
SetNuiFocus = function() end
SetTimeout = function() end
vec3 = function(x, y, z) return { x = x, y = y, z = z } end

dofile('config.lua')
dofile('config/tracks.lua')
dofile('shared/geometry.lua')
dofile('client/main.lua')
dofile('client/panel.lua')
dofile('client/npc.lua')
dofile('client/control.lua')

print('OK — client carregado (main, panel, npc, control)')
