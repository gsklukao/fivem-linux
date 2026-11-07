-- srv1_drops — bolsa de drop solta no chao.
--
-- Pedido (07/11/2026): ao morrer, os itens ficam numa BOLSA como prop no chao
-- (nao num marcador/icone) e aparece o alvo "[E] Abrir bolsa" para abrir como
-- inventario e pegar as coisas.
--
-- O prop e do ox_inventory: `inventory:dropprops true` troca o DrawMarker
-- (marcador) pelo modelo de `inventory:dropmodel` (prop_med_bag_01b). Aqui
-- entra so o alvo do ox_target, porque o ox_inventory abre drop apenas pela
-- tecla do inventario (TAB) a menos de 1,2 m do ponto.
--
-- Vale para qualquer drop: bolsa da morte (qbx_ambulancejob), item jogado
-- pela UI do inventario e /drop.

local zones = {} -- dropId -> id da zona no ox_target

local function addZone(dropId, data)
    if zones[dropId] then return end
    if type(dropId) ~= 'string' or not data or not data.coords then return end

    local instance = data.instance
    local coords = vec3(data.coords.x, data.coords.y, data.coords.z)

    zones[dropId] = exports.ox_target:addSphereZone({
        coords = coords,
        radius = 1.3,
        name = ('srv1_drops:%s'):format(dropId),
        options = {
            {
                label = 'Abrir bolsa',
                icon = 'fas fa-suitcase-medical',
                distance = 2.0,
                canInteract = function()
                    return not instance or instance == LocalPlayer.state.instance
                end,
                onSelect = function()
                    exports.ox_inventory:openInventory('drop', dropId)
                end,
            },
        },
    })
end

local function removeZone(dropId)
    local zoneId = zones[dropId]
    if not zoneId then return end

    zones[dropId] = nil
    exports.ox_target:removeZone(zoneId)
end

-- O ox_inventory transmite esses dois eventos para todos os clientes quando um
-- drop nasce ou some (timeout de 5 min da bolsa da morte, inventario esvaziado).
RegisterNetEvent('ox_inventory:createDrop', function(dropId, data)
    addZone(dropId, data)
end)

RegisterNetEvent('ox_inventory:removeDrop', function(dropId)
    removeZone(dropId)
end)

-- Ao carregar o inventario (entrar no servidor, respawn), o ox_inventory manda
-- a lista de drops que ja estavam no mundo, sem passar pelo createDrop. Sem
-- isso a bolsa largada por outro jogador apareceria sem o alvo [E].
RegisterNetEvent('ox_inventory:setPlayerInventory', function(currentDrops)
    if type(currentDrops) ~= 'table' then return end

    local alive = {}

    for dropId, data in pairs(currentDrops) do
        alive[dropId] = true
        addZone(dropId, data)
    end

    for dropId in pairs(zones) do
        if not alive[dropId] then removeZone(dropId) end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for dropId in pairs(zones) do removeZone(dropId) end
end)
