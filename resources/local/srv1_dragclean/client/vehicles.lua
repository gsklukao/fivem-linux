-- client/vehicles.lua — carros do show do Drag Clean, locais e congelados.
-- O ymap cuida dos props; aqui só os 39 veículos do Menyoo.

local spawned = {}
local failed = {}
local spawnedCount = 0

local function despawn(index)
    local entity = spawned[index]
    if entity and DoesEntityExist(entity) then DeleteEntity(entity) end
    spawned[index] = nil
    spawnedCount = math.max(0, spawnedCount - 1)
end

local function spawn(index, def)
    local model = def[1]
    local hash = GetHashKey(model)

    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        failed[index] = true
        return
    end
    if not HasModelLoaded(hash) then
        RequestModel(hash)
        return false, true
    end

    local entity = CreateVehicle(hash, def[2], def[3], def[4], def[5] or 0.0, false, false)
    if entity == 0 then
        return false
    end

    SetEntityAsMissionEntity(entity, true, true)
    SetVehicleOnGroundProperly(entity)
    SetEntityHeading(entity, def[5] or 0.0)
    FreezeEntityPosition(entity, true)
    SetEntityInvincible(entity, true)
    SetVehicleEngineOn(entity, false, true, true)
    SetVehicleUndriveable(entity, true)
    SetVehicleDoorsLocked(entity, 2)
    SetModelAsNoLongerNeeded(hash)

    spawned[index] = entity
    spawnedCount = spawnedCount + 1
    return true
end

CreateThread(function()
    while true do
        local wait = 800
        local player = GetEntityCoords(PlayerPedId())
        local created = 0
        local pending = 0

        for index, def in ipairs(DragClean.vehicles or {}) do
            local entity = spawned[index]
            if entity and not DoesEntityExist(entity) then
                spawned[index] = nil
                spawnedCount = math.max(0, spawnedCount - 1)
                entity = nil
            end

            local distance = #(player - vector3(def[2], def[3], def[4]))
            if entity and distance > 340.0 then
                despawn(index)
            elseif not entity and not failed[index] and distance <= 260.0 then
                if created >= 6 then
                    break
                end
                local ok, requested = spawn(index, def)
                if ok then
                    created = created + 1
                elseif requested == false then
                    pending = pending + 1
                end
            end
        end

        if created > 0 or pending > 0 then
            wait = 0
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for index in pairs(spawned) do despawn(index) end
end)
