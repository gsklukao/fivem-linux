-- client/blips.lua — blip de cada pista no mapa.

local blips = {}

CreateThread(function()
    Wait(500)

    for _, id in ipairs(TrackOrder or {}) do
        local track = Tracks[id]
        if track and track.blip then
            local b = AddBlipForCoord(track.origin.x, track.origin.y, track.origin.z)
            SetBlipSprite(b, track.blip.sprite or 315)
            SetBlipColour(b, track.blip.color or 1)
            SetBlipScale(b, track.blip.scale or 1.0)
            SetBlipAsShortRange(b, true)
            SetBlipDisplay(b, 4)

            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(track.label)
            EndTextCommandSetBlipName(b)

            blips[#blips + 1] = b
        end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, b in ipairs(blips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
    end
end)
