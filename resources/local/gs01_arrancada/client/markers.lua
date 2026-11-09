-- client/markers.lua — markers de referência (entrada, staging, largada, chegada, frenagem).
-- Desenha apenas os markers próximos; trigger de corrida é responsabilidade do resource de corrida.

CreateThread(function()
    if not (Arrancada.presets and Arrancada.presets.markers) then return end

    while true do
        local sleep = 500
        local pos = GetEntityCoords(PlayerPedId())

        for _, id in ipairs(TrackOrder or {}) do
            local track = Tracks[id]
            if track then
                local start = Geometry.point(track, 0.0, 0.0, 0.0)

                if #(pos - start) < 450.0 then
                    sleep = 0

                    for _, m in ipairs(track.markers or {}) do
                        local p = Geometry.point(track, m.d, m.l, 0.0)

                        if #(pos - p) < 150.0 then
                            local c = m.color or { 255, 255, 255, 90 }
                            local scale = m.scale or 1.5

                            DrawMarker(
                                m.type or 1,
                                p.x, p.y, p.z - 0.95,
                                0.0, 0.0, 0.0,
                                0.0, 0.0, 0.0,
                                scale, scale, 0.5,
                                c[1] or 255, c[2] or 255, c[3] or 255, c[4] or 90,
                                false, true, 2, false, nil, nil, false
                            )
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)
