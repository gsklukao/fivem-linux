-- client/panel.lua — abre/fecha a NUI do painel e faz a ponte com o servidor.

local isOpen = false

local function setOpen(value)
    isOpen = value
    SetNuiFocus(value, value)
    SendNUIMessage({ type = value and 'open' or 'close' })
end

RegisterNetEvent('srv1_arrancada:panel', function()
    if not isOpen then setOpen(true) end
end)

RegisterNUICallback('close', function(_, cb)
    setOpen(false)
    cb({ ok = true })
end)

RegisterNUICallback('load', function(_, cb)
    local data = lib.callback.await('srv1_arrancada:panel', false)
    cb(data or { ok = false })
end)

RegisterNUICallback('analysis', function(data, cb)
    local res = lib.callback.await('srv1_arrancada:analysis', false, data and data.runId or nil)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

RegisterNUICallback('action', function(data, cb)
    local name = data and data.name
    local args = data and data.args or {}

    local res = lib.callback.await('srv1_arrancada:panelAction', false, name, args)
    cb(res or { ok = false, msg = 'sem resposta do servidor' })
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocus(false, false) end
end)
