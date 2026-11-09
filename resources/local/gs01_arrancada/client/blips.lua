-- client/blips.lua — blip de cada pista no mapa.
--
-- A posicao vem do servidor (data/blips.json manda; sem override, a origem da
-- pista). O painel move um blip de cada vez e manda a lista nova por evento.

local blips = {}

local function clear()
    for _, b in ipairs(blips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
    end
    blips = {}
end

local function rowsFromConfig()
    local rows = {}

    for _, id in ipairs(TrackOrder or {}) do
        local t = Tracks[id]
        if t and t.blip then
            rows[#rows + 1] = {
                id = id, label = t.label,
                x = t.origin.x, y = t.origin.y, z = t.origin.z,
                sprite = t.blip.sprite, color = t.blip.color, scale = t.blip.scale,
            }
        end
    end

    return rows
end

local function rebuild(rows)
    clear()

    for _, entry in ipairs(rows or {}) do
        local x, y, z = tonumber(entry.x), tonumber(entry.y), tonumber(entry.z)
        if x and y and z then
            local b = AddBlipForCoord(x, y, z)
            SetBlipSprite(b, entry.sprite or 315)
            SetBlipColour(b, entry.color or 1)
            SetBlipScale(b, entry.scale or 1.0)
            SetBlipAsShortRange(b, true)
            SetBlipDisplay(b, 4)

            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(entry.label or entry.id or 'Arrancada')
            EndTextCommandSetBlipName(b)

            blips[#blips + 1] = b
        end
    end
end

RegisterNetEvent('srv1_arrancada:blips', function(rows)
    rebuild(rows)
end)

CreateThread(function()
    Wait(500)

    local ok, rows = pcall(function()
        return lib.callback.await('srv1_arrancada:blips', false)
    end)

    if ok and type(rows) == 'table' then
        if not (Arrancada.presets and Arrancada.presets.blips) then
            local kept = {}
            for _, row in ipairs(rows) do
                if row.moved then kept[#kept + 1] = row end
            end
            rows = kept
        end
    else
        rows = (Arrancada.presets and Arrancada.presets.blips) and rowsFromConfig() or {}
    end

    rebuild(rows)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    clear()
end)
