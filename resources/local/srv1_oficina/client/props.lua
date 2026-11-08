-- client/props.lua — box da oficina (props locais) em cada ponto.

local spawned = {}

local function loadModel(model)
    local hash = joaat(model)
    if not IsModelValid(hash) then
        print(('[srv1_oficina] prop invalido (ignorado): %s'):format(model))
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

local function spawnBay(cfg)
    local c = cfg.coords
    local h = cfg.heading or 0.0
    local list = {}

    local function add(model, dx, dy, dz, rot, collision)
        local obj = place(model, c.x + dx, c.y + dy, c.z + (dz or 0.0), (h + (rot or 0.0)) % 360.0, collision)
        if obj then list[#list + 1] = obj end
    end

    add('prop_table_04', 4.0, 3.0, 0.0, 0.0, true)
    add('prop_monitor_01a', 4.0, 3.0, 0.80, 180.0, false)
    add('prop_toolchest_01', 6.0, 1.0, 0.0, 90.0, true)

    add('prop_mp_cone_01', -6.0, -6.0, 0.0, 0.0, false)
    add('prop_mp_cone_01', -6.0, 6.0, 0.0, 0.0, false)
    add('prop_mp_cone_01', 6.0, -6.0, 0.0, 0.0, false)
    add('prop_mp_cone_01', 6.0, 6.0, 0.0, 0.0, false)

    add('prop_barrier_work05', -8.0, 0.0, 0.0, 90.0, true)
    add('prop_air_conelight', 0.0, -8.0, 0.0, 0.0, false)

    spawned[cfg.id] = list
end

local function despawnBay(id)
    local list = spawned[id]
    if not list then return end

    for _, obj in ipairs(list) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end

    spawned[id] = nil
end

CreateThread(function()
    Wait(4000)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Oficina.shops or {}) do
            local c = cfg.coords
            local dist = #(pos - vec3(c.x, c.y, c.z))

            if dist < 120.0 and not spawned[cfg.id] then
                spawnBay(cfg)
            elseif dist > 180.0 and spawned[cfg.id] then
                despawnBay(cfg.id)
            end
        end

        Wait(4000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawnBay(id) end
end)
