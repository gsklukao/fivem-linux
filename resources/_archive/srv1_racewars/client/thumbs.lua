-- client/thumbs.lua — miniaturas dos props via screenshot-basic.
-- Gera sob demanda, em um "estúdio" longe do mapa, e guarda em memória.
-- A NUI só pede os modelos da página atual; não gera 153 de uma vez.

RacewarsThumbs = {}

local cache = {}
local busy = false
local generation = 0
local active = false
local current = nil

local STUDIO = vector3(0.0, 0.0, 1000.0)

local function restore(state)
    if state.cam then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(state.cam, false)
    end
    if state.entity and DoesEntityExist(state.entity) then
        DeleteEntity(state.entity)
    end
    if state.ped then
        SetEntityVisible(state.ped, true, false)
    end
    DisplayHud(true)
    DisplayRadar(true)
    if state.hash then
        SetModelAsNoLongerNeeded(state.hash)
    end
end

local function capture(model)
    if GetResourceState('screenshot-basic') ~= 'started' then return nil end

    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return nil end

    RequestModel(hash)
    local deadline = GetGameTimer() + 2500
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then return nil end

    local min, max = GetModelDimensions(hash)
    if not min or not max then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end
    local size = max - min
    local center = STUDIO + (min + max) * 0.5
    local distance = math.max(2.0, math.max(size.x, size.y, size.z) * 1.8 + 1.0)
    local camPos = center + vector3(distance * 0.75, -distance, size.z * 0.2 + 0.4)

    local entity = CreateObject(hash, STUDIO.x, STUDIO.y, STUDIO.z, false, false, false)
    if entity == 0 then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end

    FreezeEntityPosition(entity, true)
    SetEntityCollision(entity, false, false)

    local ped = PlayerPedId()
    local cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, center.x, center.y, center.z)
    SetCamFov(cam, 35.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
    current = { cam = cam, ped = ped, entity = entity, hash = hash }
    SetEntityVisible(ped, false, false)
    DisplayHud(false)
    DisplayRadar(false)
    Wait(120)

    local done, data = false, nil
    local ok = pcall(function()
        exports['screenshot-basic']:requestScreenshot({ encoding = 'jpg', quality = 0.25 }, function(result)
            data = result
            done = true
        end)
    end)

    local shotDeadline = GetGameTimer() + 4000
    while ok and not done and GetGameTimer() < shotDeadline do Wait(10) end

    restore(current or { cam = cam, ped = ped, entity = entity, hash = hash })
    current = nil
    if not ok or not data then return nil end
    return data
end

function RacewarsThumbs.setActive(value)
    active = value and true or false
    if not active then
        generation = generation + 1
    end
end

function RacewarsThumbs.get(model)
    if not active or type(model) ~= 'string' then return nil end
    if cache[model] ~= nil then return cache[model] or nil end

    if busy then
        local waitUntil = GetGameTimer() + 6000
        while busy and GetGameTimer() < waitUntil do Wait(20) end
        if cache[model] ~= nil then return cache[model] or nil end
        if not active then return nil end
    end

    local token = generation
    busy = true
    local data = capture(model)
    busy = false

    if token ~= generation then return nil end
    cache[model] = data or false
    return data
end

function RacewarsThumbs.cancel()
    generation = generation + 1
end

function RacewarsThumbs.isBusy()
    return busy
end

function RacewarsThumbs.shutdown()
    active = false
    generation = generation + 1
    if current then
        restore(current)
        current = nil
    end
end
