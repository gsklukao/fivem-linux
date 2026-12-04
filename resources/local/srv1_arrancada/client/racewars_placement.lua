-- client/placement.lua — modo "colocar prop": a cópia segue a mira e confirma.
-- A cópia é local até o Enter; o servidor só grava depois do confirm.

RacewarsPlacement = {}

local active = nil

local function rotationToDirection(rot)
    local rz = math.rad(rot.z)
    local rx = math.rad(rot.x)
    local cosX = math.cos(rx)
    return vector3(-math.sin(rz) * cosX, math.cos(rz) * cosX, math.sin(rx))
end

local function aimHit()
    local cam = GetGameplayCamCoord()
    local direction = rotationToDirection(GetGameplayCamRot(2))
    local target = cam + direction * 60.0

    local handle = StartExpensiveSynchronousShapeTestLosProbe(
        cam.x, cam.y, cam.z,
        target.x, target.y, target.z,
        17, active and active.entity or PlayerPedId(), 7
    )
    local _, hit, coords = GetShapeTestResult(handle)
    if hit and coords then return coords end
    return nil
end

local function cleanup()
    if active and active.entity and DoesEntityExist(active.entity) then
        DeleteEntity(active.entity)
    end
    active = nil
    lib.hideTextUI()
end

local function finish(ok, state, message)
    local callback = active and active.onFinish
    cleanup()
    if callback then callback(ok, state, message) end
end

function RacewarsPlacement.isActive()
    return active ~= nil
end

function RacewarsPlacement.cancel(silent)
    if silent then
        cleanup()
    else
        finish(false, nil, 'Colocacao cancelada.')
    end
end

function RacewarsPlacement.start(model, onFinish)
    if active then return false, 'Ja existe um prop em colocacao.' end
    if type(model) ~= 'string' or model == '' then return false, 'Modelo invalido.' end

    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        return false, 'Modelo invalido ou nao instalado.'
    end

    RequestModel(hash)
    local deadline = GetGameTimer() + 3000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(10) end
    if not HasModelLoaded(hash) then
        return false, 'O modelo nao carregou.'
    end

    local hit = aimHit()
    local ped = PlayerPedId()
    local p = GetEntityCoords(ped)
    local heading = (GetGameplayCamRot(2).z + 180.0) % 360.0

    local x, y, z
    if hit then
        x, y, z = hit.x, hit.y, hit.z
    else
        local rz = math.rad(GetGameplayCamRot(2).z)
        x = p.x - math.sin(rz) * 2.0
        y = p.y + math.cos(rz) * 2.0
        z = p.z - (GetEntityHeightAboveGround(ped) or 1.0)
    end

    local entity = CreateObject(hash, x, y, z, false, false, false)
    if entity == 0 then
        SetModelAsNoLongerNeeded(hash)
        return false, 'Falha ao criar a copia.'
    end

    SetEntityAsMissionEntity(entity, true, true)
    SetEntityCollision(entity, false, false)
    SetEntityAlpha(entity, 180, false)
    FreezeEntityPosition(entity, true)
    SetEntityHeading(entity, heading)
    SetModelAsNoLongerNeeded(hash)

    active = {
        entity = entity,
        model = model,
        x = x, y = y, z = z,
        heading = heading,
        onFinish = onFinish,
    }

    lib.showTextUI('[Enter] confirmar  ·  [Backspace] cancelar  ·  [Q/E] girar', {
        position = 'right-center',
    })

    CreateThread(function()
        while active do
            Wait(0)
            if IsEntityDead(PlayerPedId()) then
                finish(false, nil, 'Colocacao cancelada: voce morreu.')
                return
            end

            DisableControlAction(0, 44, true)
            DisableControlAction(0, 38, true)

            if IsControlJustPressed(0, 176) then
                local result = lib.callback.await('srv1_racewars:mutate', false, {
                    action = 'add',
                    kind = 'props',
                    data = {
                        model = active.model,
                        x = active.x, y = active.y, z = active.z,
                        heading = active.heading,
                    },
                })

                if result and result.ok then
                    finish(true, result.state, 'Prop criado.')
                    return
                end

                lib.notify({
                    title = 'RaceWars',
                    description = (result and result.msg) or 'Falha ao salvar o prop.',
                    type = 'error',
                })
            elseif IsControlJustPressed(0, 177) then
                finish(false, nil, 'Colocacao cancelada.')
                return
            end

            if IsDisabledControlPressed(0, 44) then
                active.heading = (active.heading + 1.5) % 360.0
                SetEntityHeading(active.entity, active.heading)
            elseif IsDisabledControlPressed(0, 38) then
                active.heading = (active.heading - 1.5) % 360.0
                SetEntityHeading(active.entity, active.heading)
            end

            local target = aimHit()
            if target then
                active.x, active.y, active.z = target.x, target.y, target.z
                SetEntityCoords(active.entity, target.x, target.y, target.z, false, false, false, false)
            end
        end
    end)

    return true
end

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if active then cleanup() end
end)
