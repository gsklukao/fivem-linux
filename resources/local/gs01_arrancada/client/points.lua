-- client/points.lua — desenha os pontos de pista cadastrados pelo staff.
-- So recebe dados quem tem ACE: o servidor filtra em points.lua.

local points = {}

local STYLE = {
    start     = { color = { 0, 255, 120, 130 }, label = 'LARGADA' },
    finish    = { color = { 255, 60, 60, 130 }, label = 'CHEGADA' },
    garage    = { color = { 0, 170, 255, 130 }, label = 'GARAGEM' },
    admin     = { color = { 255, 200, 0, 130 }, label = 'ADMIN' },
    interact  = { color = { 200, 120, 255, 130 }, label = 'INTERACAO' },
    checkpoint = { color = { 255, 140, 20, 120 }, label = 'CHECKPOINT' },
}

local function drawText(x, y, z, text, scale)
    SetTextScale(0.32 * (scale or 1.0), 0.32 * (scale or 1.0))
    SetTextFont(4)
    SetTextProportional(true)
    SetTextCentre(true)
    SetTextColour(255, 255, 255, 225)
    SetTextOutline()
    SetTextEntry('STRING')
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

local function drawMarker(pos, style, label, scale)
    local c = style.color
    DrawMarker(1, pos.x, pos.y, pos.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        scale, scale, 0.6,
        c[1], c[2], c[3], c[4],
        false, true, 2, false, nil, nil, false)

    drawText(pos.x, pos.y, pos.z + 1.2, ('%s  %.1f'):format(label, pos.z), 1.0)
end

local function received(data)
    points = type(data) == 'table' and data or {}
end

RegisterNetEvent('srv1_arrancada:points', received)

CreateThread(function()
    Wait(1500)
    local ok, data = pcall(function()
        return lib.callback.await('srv1_arrancada:pointsList', false)
    end)
    if ok then received(data) end
end)

CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local drew = false
        local nearest = 150.0

        for trackId, track in pairs(points) do
            local _ = trackId
            for kind, point in pairs(track) do
                if kind ~= 'checkpoints' and type(point) == 'table' and point.x then
                    local p = vec3(point.x, point.y, point.z)
                    local dist = #(pos - p)
                    nearest = math.min(nearest, dist)
                    if dist < 80.0 then
                        local style = STYLE[kind] or STYLE.interact
                        drawMarker(p, style, style.label, 2.0)
                        drew = true
                    end
                end
            end

            for i, cp in ipairs(track.checkpoints or {}) do
                if cp.x then
                    local p = vec3(cp.x, cp.y, cp.z)
                    local dist = #(pos - p)
                    nearest = math.min(nearest, dist)
                    if dist < 80.0 then
                        drawMarker(p, STYLE.checkpoint, ('CHECKPOINT %d'):format(i), 1.5)
                        drew = true
                    end
                end
            end
        end

        Wait(drew and 0 or (nearest < 300.0 and 200 or 1000))
    end
end)
