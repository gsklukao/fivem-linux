-- client/shop.lua — NPC/blip da oficina fisica.

local spawned = {}

local function notify(text, kind)
    lib.notify({ title = 'Oficina', description = text, type = kind or 'inform', duration = 6000 })
end

local function spawnNpc(cfg)
    local hash = joaat('s_m_m_autoshop_01')
    if not IsModelValid(hash) then return end

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return end

    local p = cfg.coords
    local ped = CreatePed(4, hash, p.x, p.y, p.z, cfg.heading or 0.0, false, true)
    SetModelAsNoLongerNeeded(hash)
    if not ped or ped == 0 then return end

    SetEntityAsMissionEntity(ped, true, true)
    PlaceObjectOnGroundProperly(ped)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'oficina_' .. cfg.id,
            label = 'Abrir painel da oficina',
            icon = 'fa-wrench',
            onSelect = function()
                local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                if veh == 0 then
                    notify('Entre em um veiculo para abrir o painel.', 'error')
                    return
                end
                TriggerEvent('srv1_oficina:open', GetVehicleNumberPlateText(veh), cfg.id)
            end,
        },
        {
            name = 'oficina_dyno_' .. cfg.id,
            label = 'Rodar dinamometro',
            icon = 'fa-gauge-high',
            onSelect = function()
                TriggerEvent('srv1_oficina:dyno', cfg.id)
            end,
        },
    })

    spawned[cfg.id] = ped
end

local function despawnNpc(id)
    local ped = spawned[id]
    if ped and DoesEntityExist(ped) then
        pcall(function() exports.ox_target:removeLocalEntity(ped) end)
        DeleteEntity(ped)
    end
    spawned[id] = nil
end

CreateThread(function()
    for _, cfg in ipairs(Oficina.shops or {}) do
        local blip = AddBlipForCoord(cfg.coords.x, cfg.coords.y, cfg.coords.z)
        SetBlipSprite(blip, 72)
        SetBlipColour(blip, 5)
        SetBlipScale(blip, 0.9)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(cfg.label)
        EndTextCommandSetBlipName(blip)
    end

    Wait(3000)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Oficina.shops or {}) do
            local p = cfg.coords
            local dist = #(pos - vec3(p.x, p.y, p.z))

            if dist < 90.0 and not spawned[cfg.id] then
                spawnNpc(cfg)
            elseif dist > 150.0 and spawned[cfg.id] then
                despawnNpc(cfg.id)
            end
        end

        Wait(3000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawnNpc(id) end
end)
