-- client/main.lua — abre o painel da oficina para o veiculo atual.

local function notify(text, kind)
    lib.notify({
        title = 'Oficina',
        description = text,
        type = kind or 'inform',
        duration = 6000,
    })
end

RegisterCommand('oficina', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh == 0 then
        notify('Entre em um veiculo para abrir o painel.', 'error')
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    TriggerEvent('srv1_oficina:open', plate)
end, false)

TriggerEvent('chat:addSuggestion', '/oficina', 'Abre o painel da oficina para o veiculo atual')
