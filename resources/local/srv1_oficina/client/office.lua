-- client/office.lua — sala do dono (props + acesso). Nao e MLO: e uma area privada no shop.

local spawned = {}
local statusCache = {}

local function loadModel(model)
    local hash = joaat(model)
    if not IsModelValid(hash) then
        print(('[srv1_oficina] prop invalido na sala: %s'):format(model))
        return nil
    end

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return nil end

    return hash
end

local function place(model, x, y, z, heading, collision)
    local hash = loadModel(model)
    if not hash then return nil end

    local obj = CreateObject(hash, x, y, z, false, true, false)
    SetModelAsNoLongerNeeded(hash)
    if not obj or obj == 0 then return nil end

    PlaceObjectOnGroundProperly(obj)
    SetEntityRotation(obj, 0.0, 0.0, heading, 2, true)
    FreezeEntityPosition(obj, true)
    SetEntityCollision(obj, collision, collision)
    SetEntityAsMissionEntity(obj, true, true)

    return obj
end

local function spawnOffice(cfg, status)
    local c = cfg.coords
    local h = cfg.heading or 0.0
    local list = {}

    local desk = place('prop_table_04', c.x - 6.0, c.y - 3.0, c.z, h, true)
    if desk then list[#list + 1] = desk end

    local monitor = place('prop_monitor_01a', c.x - 6.0, c.y - 3.0, c.z + 0.80, (h + 180.0) % 360.0, false)
    if monitor then list[#list + 1] = monitor end

    local chair = place('prop_chair_01a', c.x - 6.0, c.y - 1.6, c.z, (h + 180.0) % 360.0, true)
    if chair then list[#list + 1] = chair end

    if not status or not status.mine then
        local barrier = place('prop_barrier_work05', c.x - 3.4, c.y - 3.0, c.z, (h + 90.0) % 360.0, true)
        if barrier then list[#list + 1] = barrier end
    end

    if monitor and status and status.mine then
        exports.ox_target:addLocalEntity(monitor, {
            {
                name = 'oficina_office_' .. cfg.id,
                label = 'Painel do dono',
                icon = 'fa-desktop',
                onSelect = function()
                    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                    if veh == 0 then
                        lib.notify({ title = 'Oficina', description = 'Entre no carro para abrir o painel.', type = 'error' })
                        return
                    end
                    TriggerEvent('srv1_oficina:open', GetVehicleNumberPlateText(veh), cfg.id)
                end,
            },
        })
    end

    spawned[cfg.id] = list
end

local function despawnOffice(id)
    local list = spawned[id]
    if not list then return end

    for _, obj in ipairs(list) do
        if DoesEntityExist(obj) then
            pcall(function() exports.ox_target:removeLocalEntity(obj) end)
            DeleteEntity(obj)
        end
    end

    spawned[id] = nil
end

CreateThread(function()
    Wait(5000)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Oficina.shops or {}) do
            local c = cfg.coords
            local dist = #(pos - vec3(c.x, c.y, c.z))

            if dist < 110.0 and not spawned[cfg.id] then
                if statusCache[cfg.id] == nil then
                    statusCache[cfg.id] = lib.callback.await('srv1_oficina:shopStatus', false, cfg.id)
                end
                spawnOffice(cfg, statusCache[cfg.id])
            elseif dist > 170.0 and spawned[cfg.id] then
                despawnOffice(cfg.id)
            end
        end

        Wait(5000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawnOffice(id) end
end)
