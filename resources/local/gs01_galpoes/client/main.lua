-- client/main.lua — blips, targets e menus dos galpoes.
--
-- O chao de cada porta e resolvido com GetGroundZFor_3dCoord quando o jogador
-- chega perto: nenhum blip/marker fica flutuando por causa de z do config.

local spots = {}
local blips = {}
local zones = {}
local sellRate = 0.60

local function notify(text, kind)
    lib.notify({
        title = 'Galpoes',
        description = text,
        type = kind or 'inform',
        duration = 7000,
    })
end

local function groundZ(x, y, z)
    local found, gz = GetGroundZFor_3dCoord(x, y, z + 40.0, false)
    if found and gz and gz > -100.0 then return gz end
    return z
end

local function colorFor(spot)
    if spot.mine then return 2 end
    if spot.sold then return 3 end
    return Galpoes.blip.color or 5
end

local function upsertBlip(spot)
    local z = groundZ(spot.door.x, spot.door.y, spot.door.z)
    local coords = vector3(spot.door.x, spot.door.y, z + 1.0)

    if blips[spot.id] and DoesBlipExist(blips[spot.id]) then
        SetBlipCoords(blips[spot.id], coords.x, coords.y, coords.z)
        SetBlipSprite(blips[spot.id], Galpoes.blip.sprite)
        SetBlipColour(blips[spot.id], colorFor(spot))
        return
    end

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, Galpoes.blip.sprite)
    SetBlipColour(blip, colorFor(spot))
    SetBlipScale(blip, Galpoes.blip.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(spot.mine and (spot.label .. ' (seu)') or spot.label)
    EndTextCommandSetBlipName(blip)
    blips[spot.id] = blip
end

-- ---------------------------------------------------------------- menus

local function nearestPlayers(maxDist)
    local out = {}
    local ped = PlayerPedId()
    local me = GetEntityCoords(ped)
    local myId = GetPlayerServerId(PlayerId())

    for _, pid in ipairs(GetActivePlayers()) do
        local sid = GetPlayerServerId(pid)
        if sid ~= myId then
            local other = GetEntityCoords(GetPlayerPed(pid))
            local dist = #(me - other)
            if dist <= (maxDist or 5.0) then
                out[#out + 1] = { id = sid, label = GetPlayerName(pid) }
            end
        end
    end

    return out
end

local function manage(spot)
    local players = nearestPlayers(6.0)
    local options = {
        {
            title = ('%s'):format(spot.label),
            description = ('%d vagas · chaveiros: %s'):format(spot.slots, 'veja abaixo'),
            icon = 'warehouse',
            readOnly = true,
        },
        {
            title = 'Renomear galpao',
            icon = 'pen',
            onSelect = function()
                local input = lib.inputDialog('Renomear galpao', {
                    { type = 'input', label = 'Nome', default = spot.label, required = true, min = 3, max = 80 },
                })
                if not input then return end
                local res = lib.callback.await('srv1_galpoes:manage', false, spot.id, 'rename', { label = input[1] })
                notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
                refresh()
            end,
        },
        {
            title = 'Abrir garagem',
            description = 'Use o ponto de acesso da garagem no local',
            icon = 'car',
            onSelect = function()
                notify('A garagem fica no ponto de acesso do galpao: use o target dela.', 'inform')
            end,
        },
    }

    if #players > 0 then
        options[#options + 1] = {
            title = 'Dar chave a jogador proximo',
            icon = 'key',
            onSelect = function()
                local list = {}
                for _, p in ipairs(players) do
                    list[#list + 1] = {
                        title = p.label,
                        icon = 'user',
                        onSelect = function()
                            local res = lib.callback.await('srv1_galpoes:manage', false, spot.id, 'keyholder_add', { source = p.id })
                            notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
                            manage(spot)
                        end,
                    }
                end
                lib.registerContext({ id = 'galpoes_players', title = 'Jogadores proximos', options = list })
                lib.showContext('galpoes_players')
            end,
        }
    end

    options[#options + 1] = {
        title = 'Adicionar chaveiro por citizenid',
        icon = 'id-card',
        onSelect = function()
            local input = lib.inputDialog('Chaveiro', {
                { type = 'input', label = 'Citizenid', required = true, min = 3, max = 20 },
            })
            if not input then return end
            local res = lib.callback.await('srv1_galpoes:manage', false, spot.id, 'keyholder_add', { citizenid = input[1] })
            notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
        end,
    }

    if #players > 0 then
        options[#options + 1] = {
            title = 'Transferir galpao',
            description = 'Para um jogador ao seu lado',
            icon = 'right-left',
            onSelect = function()
                local list = {}
                for _, p in ipairs(players) do
                    list[#list + 1] = {
                        title = p.label,
                        icon = 'user',
                        onSelect = function()
                            local res = lib.callback.await('srv1_galpoes:manage', false, spot.id, 'transfer', { source = p.id })
                            notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
                            refresh()
                        end,
                    }
                end
                lib.registerContext({ id = 'galpoes_transfer', title = 'Transferir para', options = list })
                lib.showContext('galpoes_transfer')
            end,
        }
    end

    options[#options + 1] = {
        title = 'Vender galpao ao estado',
        description = ('Devolve %d%% do valor pago'):format(math.floor((sellRate or 0.6) * 100)),
        icon = 'money-bill-transfer',
        onSelect = function()
            local confirm = lib.alertDialog({
                header = 'Vender galpao',
                content = ('Vender %s e receber R$ %d? Os carros guardados voltam para a garagem publica.'):format(
                    spot.label, math.floor(spot.price * (sellRate or 0.6))),
                centered = true,
                cancel = true,
            })
            if confirm ~= 'confirm' then return end

            local res = lib.callback.await('srv1_galpoes:manage', false, spot.id, 'sell')
            notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
            refresh()
        end,
    }

    lib.registerContext({ id = 'galpoes_manage', title = spot.label, options = options })
    lib.showContext('galpoes_manage')
end

local function buyMenu(spot)
    local balance
    local ok, data = pcall(function() return exports.qbx_core:GetPlayerData() end)
    if ok then balance = data end
    local money = balance and balance.money or nil

    local lines = {
        ('Preco: R$ %d'):format(spot.price),
        ('Vagas: %d'):format(spot.slots),
        'Pagamento: dinheiro na mao e, se faltar, banco.',
    }
    if money then
        lines[#lines + 1] = ('Seu saldo: R$ %d em dinheiro + R$ %d no banco'):format(
            tonumber(money.cash) or 0, tonumber(money.bank) or 0)
    end

    lib.registerContext({
        id = 'galpoes_buy',
        title = spot.label,
        options = {
            { title = 'Comprar galpao', description = table.concat(lines, ' · '), icon = 'cart-shopping', onSelect = function()
                local res = lib.callback.await('srv1_galpoes:buy', false, spot.id)
                notify(res and res.msg or 'falhou', res and res.ok and 'success' or 'error')
                refresh()
            end },
            { title = 'Cancelar', icon = 'xmark', onSelect = function() end },
        },
    })
    lib.showContext('galpoes_buy')
end

-- ---------------------------------------------------------------- zonas

local function addZone(spot)
    if zones[spot.id] then return end

    local z = groundZ(spot.door.x, spot.door.y, spot.door.z)
    local coords = vector3(spot.door.x, spot.door.y, z + 0.4)
    local zoneId = exports.ox_target:addSphereZone({
        coords = coords,
        radius = 2.2,
        debug = false,
        options = {
            {
                name = 'srv1_galpao_' .. spot.id,
                label = spot.mine and 'Gerenciar galpao' or (spot.sold and 'Galpao de outro dono' or 'Comprar galpao'),
                icon = 'warehouse',
                canInteract = function()
                    return not spot.sold or spot.mine
                end,
                onSelect = function()
                    if spot.mine then manage(spot) else buyMenu(spot) end
                end,
            },
        },
    })

    zones[spot.id] = zoneId
end

local function clearZones()
    for id, zoneId in pairs(zones) do
        pcall(function() exports.ox_target:removeZone(zoneId) end)
        zones[id] = nil
    end
end

-- ---------------------------------------------------------------- estado

function refresh()
    local res = lib.callback.await('srv1_galpoes:list', false)
    if not res or not res.ok then return end

    spots = res.spots or {}
    sellRate = tonumber(res.sellRate) or 0.60

    for _, spot in ipairs(spots) do
        upsertBlip(spot)
    end
end

RegisterNetEvent('srv1_galpoes:refresh', function()
    refresh()
end)

-- Zonas criadas so quando o jogador chega perto: o chao e recalculado com
-- colisao carregada e nao herdamos z errado do config.
CreateThread(function()
    while true do
        if #spots > 0 then
            local me = GetEntityCoords(PlayerPedId())

            for _, spot in ipairs(spots) do
                local dist = #(me - vector3(spot.door.x, spot.door.y, spot.door.z))
                if dist <= 120.0 and not zones[spot.id] then
                    addZone(spot)
                elseif dist > 180.0 and zones[spot.id] then
                    pcall(function() exports.ox_target:removeZone(zones[spot.id]) end)
                    zones[spot.id] = nil
                end
            end
        end

        Wait(3000)
    end
end)

CreateThread(function()
    -- espera o personagem carregar de verdade
    for _ = 1, 30 do
        local ok, data = pcall(function() return exports.qbx_core:GetPlayerData() end)
        if ok and data then break end
        Wait(1000)
    end
    Wait(1000)
    refresh()
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    clearZones()
end)
