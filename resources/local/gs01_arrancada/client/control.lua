-- client/control.lua — posto de controle (mesa + monitor) que abre o painel.
-- Enquanto o MLO dedicado não entra, o painel fica num ponto físico na entrada da pista.

local spawned = {}

local function pointOf(cfg)
    local ok, p = pcall(function()
        return exports.srv1_arrancada_maps:getPoint(cfg.track, cfg.d, cfg.l)
    end)
    if not ok or not p then return nil end
    return p
end

local function headingOf(cfg)
    local ok, rot = pcall(function()
        return exports.srv1_arrancada_maps:getRotation(cfg.track)
    end)
    if not ok or not rot then rot = 0.0 end
    return (rot + (cfg.face or 0.0)) % 360.0
end

local function loadModel(model)
    local hash = joaat(model)
    if not IsModelValid(hash) then
        print(('[srv1_arrancada] modelo invalido no posto: %s'):format(model))
        return nil
    end

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return nil end

    return hash
end

local function spawn(cfg, p)
    local tableHash = loadModel('prop_table_04')
    local monitorHash = loadModel('prop_monitor_01a')
    if not monitorHash then return end

    local heading = headingOf(cfg)
    local tableObj = nil

    if tableHash then
        tableObj = CreateObject(tableHash, p.x, p.y, p.z, false, true, false)
        if tableObj and tableObj ~= 0 then
            PlaceObjectOnGroundProperly(tableObj)
            SetEntityRotation(tableObj, 0.0, 0.0, heading, 2, true)
            FreezeEntityPosition(tableObj, true)
            SetEntityAsMissionEntity(tableObj, true, true)
        else
            tableObj = nil
        end
    end

    local monitor = CreateObject(
        monitorHash,
        p.x, p.y, p.z + (tableObj and 0.78 or 0.12),
        false, true, false
    )
    if not monitor or monitor == 0 then
        if tableObj and DoesEntityExist(tableObj) then DeleteEntity(tableObj) end
        return
    end

    SetEntityRotation(monitor, 0.0, 0.0, (heading + 180.0) % 360.0, 2, true)
    FreezeEntityPosition(monitor, true)
    SetEntityAsMissionEntity(monitor, true, true)

    ox_target:addLocalEntity(monitor, {
        {
            name = 'arr_panel_' .. cfg.id,
            label = 'Abrir painel da arrancada',
            icon = 'fa-desktop',
            onSelect = function()
                TriggerEvent('srv1_arrancada:panel')
            end,
        },
    })

    spawned[cfg.id] = { table = tableObj, monitor = monitor }
end

local function despawn(id)
    local entry = spawned[id]
    if not entry then return end

    if entry.monitor and DoesEntityExist(entry.monitor) then
        pcall(function() ox_target:removeLocalEntity(entry.monitor) end)
        DeleteEntity(entry.monitor)
    end

    if entry.table and DoesEntityExist(entry.table) then
        DeleteEntity(entry.table)
    end

    spawned[id] = nil
end

CreateThread(function()
    Wait(3500)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Arrancada.panels or {}) do
            local p = pointOf(cfg)
            if p then
                local dist = #(pos - vec3(p.x, p.y, p.z))

                if dist < 100.0 and not spawned[cfg.id] then
                    spawn(cfg, p)
                elseif dist > 160.0 and spawned[cfg.id] then
                    despawn(cfg.id)
                end
            end
        end

        Wait(3000)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end

    local ids = {}
    for id in pairs(spawned) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do despawn(id) end
end)
