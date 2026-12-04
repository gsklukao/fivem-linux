-- client/extras.lua — blips e textos 3D administrados pelo painel.

RacewarsExtras = {}

local blips = {}
local texts = {}

local function drawText3D(x, y, z, message, size, color)
    SetDrawOrigin(x, y, z, 0)
    SetTextFont(4)
    SetTextScale(0.0, size)
    SetTextColour(color[1], color[2], color[3], color[4])
    SetTextCentre(true)
    SetTextOutline()
    SetTextDropshadow(1, 0, 0, 0, 200)

    local lines = {}
    for line in tostring(message):gmatch('[^\n]+') do lines[#lines + 1] = line end
    if #lines == 0 then lines[1] = tostring(message) end

    for index, line in ipairs(lines) do
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(line)
        EndTextCommandDisplayText(0.0, (index - 1) * 0.05)
    end

    ClearDrawOrigin()
end

function RacewarsExtras.applyState(state)
    for _, blip in ipairs(blips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
    blips = {}

    for _, entry in ipairs((state and state.blips) or {}) do
        if entry.enabled ~= false then
            local blip = AddBlipForCoord(entry.x, entry.y, entry.z)
            SetBlipSprite(blip, entry.sprite or 315)
            SetBlipColour(blip, entry.color or 1)
            SetBlipScale(blip, entry.scale or 0.9)
            SetBlipAsShortRange(blip, false)
            SetBlipDisplay(blip, 4)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(entry.label or 'RaceWars')
            EndTextCommandSetBlipName(blip)
            blips[#blips + 1] = blip
        end
    end

    texts = (state and state.texts) or {}
end

CreateThread(function()
    while true do
        local active = false
        if #texts > 0 then
            local player = GetEntityCoords(PlayerPedId())
            for _, entry in ipairs(texts) do
                if entry.enabled ~= false then
                    local distance = #(vector3(entry.x, entry.y, entry.z) - player)
                    if distance <= (entry.range or 50.0) then
                        drawText3D(entry.x, entry.y, entry.z, entry.text, entry.size or 0.55,
                            { entry.r or 255, entry.g or 140, entry.b or 40, entry.a or 255 })
                        active = true
                    end
                end
            end
        end
        Wait(active and 0 or 500)
    end
end)
