-- client/workshop.lua — props colocados pelo dono, blips e remoção.

local loaded = {}
local objects = {}
local blips = {}

local function loadModel(model)
    local hash = joaat(model)
    if not IsModelValid(hash) then return nil end

    RequestModel(hash)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return nil end

    return hash
end

local function clear(shopId)
    for _, obj in ipairs(objects[shopId] or {}) do
        if DoesEntityExist(obj) then
            pcall(function() exports.ox_target:removeLocalEntity(obj) end)
            DeleteEntity(obj)
        end
    end
    objects[shopId] = {}

    if blips[shopId] then
        if DoesBlipExist(blips[shopId]) then RemoveBlip(blips[shopId]) end
        blips[shopId] = nil
    end

    loaded[shopId] = nil
end

local function spawnProps(shopId, data)
    clear(shopId)
    objects[shopId] = {}

    for _, row in ipairs(data.props or {}) do
        local hash = loadModel(row.model)
        if hash and HasModelLoaded(hash) then
            local obj = CreateObject(hash, row.x + 0.0, row.y + 0.0, row.z + 0.0, false, true, false)
            SetModelAsNoLongerNeeded(hash)

            if obj and obj ~= 0 then
                PlaceObjectOnGroundProperly(obj)
                SetEntityRotation(obj, 0.0, 0.0, row.heading or 0.0, 2, true)
                FreezeEntityPosition(obj, true)
                SetEntityCollision(obj, true, true)
                SetEntityAsMissionEntity(obj, true, true)
                objects[shopId][#objects[shopId] + 1] = obj

                if data.mine then
                    local propId = tonumber(row.id)
                    exports.ox_target:addLocalEntity(obj, {
                        {
                            name = 'oficina_prop_' .. tostring(propId),
                            label = 'Remover prop (50%)',
                            icon = 'fa-trash',
                            onSelect = function()
                                local res = lib.callback.await('srv1_oficina:workshopRemove', false, shopId, propId, nil)
                                if res and res.ok then
                                    lib.notify({ title = 'Oficina', description = res.msg or 'removido', type = 'success' })
                                    TriggerEvent('srv1_oficina:workshopRefresh', shopId)
                                else
                                    lib.notify({ title = 'Oficina', description = (res and res.msg) or 'falha', type = 'error' })
                                end
                            end,
                        },
                    })
                end

                if row.kind == 'sign' then
                    local blip = AddBlipForCoord(row.x, row.y, row.z)
                    SetBlipSprite(blip, 72)
                    SetBlipColour(blip, 5)
                    SetBlipScale(blip, 0.9)
                    SetBlipAsShortRange(blip, true)
                    BeginTextCommandSetBlipName('STRING')
                    AddTextComponentSubstringPlayerName(data.label or 'Oficina')
                    EndTextCommandSetBlipName(blip)
                    blips[shopId] = blip
                end
            end
        end
    end

    loaded[shopId] = true
end

local function refresh(shopId)
    local data = lib.callback.await('srv1_oficina:workshopProps', false, shopId)
    if data and data.ok then spawnProps(shopId, data) end
end

CreateThread(function()
    Wait(6000)

    while true do
        local pos = GetEntityCoords(PlayerPedId())

        for _, cfg in ipairs(Oficina.shops or {}) do
            local c = cfg.coords
            local dist = #(pos - vec3(c.x, c.y, c.z))

            if dist < 120.0 and not loaded[cfg.id] then
                refresh(cfg.id)
            elseif dist > 180.0 and loaded[cfg.id] then
                clear(cfg.id)
            end
        end

        Wait(5000)
    end
end)

RegisterNetEvent('srv1_oficina:workshopRefresh', function(shopId)
    if loaded[shopId] then refresh(shopId) end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local ids = {}
    for id in pairs(loaded) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do clear(id) end
end)
