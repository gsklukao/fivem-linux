-- client/main.lua — abre o painel da oficina para o veiculo atual.

local function notify(text, kind)
    lib.notify({
        title = 'Oficina',
        description = text,
        type = kind or 'inform',
        duration = 6000,
    })
end

local function nearestShopId()
    local pos = GetEntityCoords(PlayerPedId())
    local best, bestDist = nil, 60.0

    for _, shop in ipairs(Oficina.shops or {}) do
        local d = #(pos - shop.coords)
        if d < bestDist then best, bestDist = shop.id, d end
    end

    return best or 'lsia'
end

local function showCars()
    local street, pro = {}, {}

    for model, cfg in pairs(Oficina.vehicles or {}) do
        local line = ('• %s  (%s)'):format(cfg.label, model)
        if cfg.class == 'pro' then
            pro[#pro + 1] = line
        else
            street[#street + 1] = line
        end
    end

    table.sort(street)
    table.sort(pro)

    lib.alertDialog({
        header = 'Carros homologados para arrancada',
        content = 'STREET\n' .. table.concat(street, '\n')
            .. '\n\nPRO\n' .. table.concat(pro, '\n'),
        centered = true,
        cancel = true,
    })
end

RegisterCommand('oficina', function(_, args)
    local sub = (args[1] or ''):lower()

    if sub == 'carros' then
        showCars()
        return
    end

    if sub == 'dyno' then
        TriggerEvent('srv1_oficina:dyno', nearestShopId())
        return
    end

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh == 0 then
        notify('Entre em um veiculo para abrir o painel.', 'error')
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    TriggerEvent('srv1_oficina:open', plate, nearestShopId())
end, false)

TriggerEvent('chat:addSuggestion', '/oficina', 'Abre o painel da oficina para o veiculo atual')
