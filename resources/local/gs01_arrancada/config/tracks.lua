--[[
    srv1_arrancada_maps — config/tracks.lua

    Layout paramétrico: a pista é descrita por origem + rumo (bearing) + distância.
    Nada de coordenada solta no código: tudo é derivado em shared/geometry.lua.

    ATENÇÃO: os presets abaixo são PONTO DE PARTIDA, não calibração final.
    O eixo real do aeroporto é capturado no jogo:
        /pista origem   (parar na linha de largada)
        /pista rumo     (mirar no fim da pista)
        /pista testar   (ver o layout antes de salvar)
        /pista salvar   (imprime o bloco para colar aqui)

    bearing = graus a partir do norte, sentido horário (0 = N, 90 = L, 180 = S, 270 = O)
]]

Tracks = {
    lsia = {
        id = 'lsia',
        label = 'LSIA — Arrancada Sul',
        shortLabel = 'LSIA',
        distanceLabel = '1/4',

        -- Âncora: Air Depot. Ponto de largada aproximado; calibrar no jogo.
        origin = vec3(-1244.35, -3391.39, 13.94),
        bearing = 30.0,
        distance = 402.34,
        shutdown = 320.0,
        laneOffset = 5.0,
        calibrated = false,

        blip = { sprite = 315, color = 1, scale = 1.0 },

        markers = {
            { id = 'entrada',  d = -60.0, l = 0.0, type = 1, scale = 2.0, color = { 255, 200, 0, 90 } },
            { id = 'staging',  d = -14.0, l = 0.0, type = 1, scale = 1.6, color = { 0, 200, 255, 90 } },
            { id = 'largada',  d = 0.0,   l = 0.0, type = 1, scale = 1.6, color = { 0, 255, 120, 110 } },
            { id = 'chegada',  d = 402.34, l = 0.0, type = 1, scale = 1.8, color = { 255, 60, 60, 110 } },
            { id = 'frenagem', d = 530.0, l = 0.0, type = 1, scale = 1.4, color = { 255, 120, 0, 70 } },
        },

        gates = {
            { model = 'prop_barrier_work05', d = 0.0,    l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 0.0,    l = 9.0,  rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 402.34, l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 402.34, l = 9.0,  rot = 90.0, collision = true },
        },

        edges = {
            { model = 'prop_mp_cone_01',   from = 6.0,  to = 396.0, step = 15.0, l = 7.0, collision = false },
            { model = 'prop_air_lights_02a', from = 30.0, to = 390.0, step = 60.0, l = 9.0, collision = false },
        },

        extras = {
            { model = 'prop_barrier_work05', d = -40.0, l = -6.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = -40.0, l = 6.0,  rot = 90.0, collision = true },
            { model = 'prop_sign_road_01a',  d = -55.0, l = 8.0,  rot = 0.0,  collision = false },
            { model = 'prop_air_conelight',  d = 0.0,   l = 0.0,  rot = 0.0,  collision = false },
        },

        spawn = { d = -3.0, l = 0.0 },
    },

    sandy = {
        id = 'sandy',
        label = 'Sandy Shores — Arrancada Norte',
        shortLabel = 'SANDY',
        distanceLabel = '1/8',

        -- Âncora: hangar de Sandy. Ponto de largada aproximado; calibrar no jogo.
        origin = vec3(1757.74, 3296.13, 41.15),
        bearing = 330.0,
        distance = 201.17,
        shutdown = 220.0,
        laneOffset = 5.0,
        calibrated = false,

        blip = { sprite = 315, color = 1, scale = 1.0 },

        markers = {
            { id = 'entrada',  d = -50.0,  l = 0.0, type = 1, scale = 2.0, color = { 255, 200, 0, 90 } },
            { id = 'staging',  d = -12.0,  l = 0.0, type = 1, scale = 1.6, color = { 0, 200, 255, 90 } },
            { id = 'largada',  d = 0.0,    l = 0.0, type = 1, scale = 1.6, color = { 0, 255, 120, 110 } },
            { id = 'chegada',  d = 201.17, l = 0.0, type = 1, scale = 1.8, color = { 255, 60, 60, 110 } },
            { id = 'frenagem', d = 350.0,  l = 0.0, type = 1, scale = 1.4, color = { 255, 120, 0, 70 } },
        },

        gates = {
            { model = 'prop_barrier_work05', d = 0.0,    l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 0.0,    l = 9.0,  rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 201.17, l = -9.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = 201.17, l = 9.0,  rot = 90.0, collision = true },
        },

        edges = {
            { model = 'prop_mp_cone_01',     from = 6.0,  to = 195.0, step = 15.0, l = 7.0, collision = false },
            { model = 'prop_air_lights_02a', from = 30.0, to = 180.0, step = 60.0, l = 9.0, collision = false },
        },

        extras = {
            { model = 'prop_barrier_work05', d = -35.0, l = -6.0, rot = 90.0, collision = true },
            { model = 'prop_barrier_work05', d = -35.0, l = 6.0,  rot = 90.0, collision = true },
            { model = 'prop_sign_road_01a',  d = -48.0, l = 8.0,  rot = 0.0,  collision = false },
            { model = 'prop_air_conelight',  d = 0.0,   l = 0.0,  rot = 0.0,  collision = false },
        },

        spawn = { d = -3.0, l = 0.0 },
    },

    dragclean = {
        id = 'dragclean',
        label = 'Sandy — Drag Clean',
        shortLabel = 'DRAG CLEAN',
        distanceLabel = '1/4',

        -- Pista do asset Drag_Clean_v1.0.ymap (Menyoo: 1575,3221 -> 1190,3122).
        origin = vec3(1575.85, 3221.53, 39.91),
        bearing = 255.57,
        distance = 398.26,
        shutdown = 480.0,
        laneOffset = 5.0,
        calibrated = false,

        blip = { sprite = 315, color = 5, scale = 1.0 },

        markers = {
            { id = 'entrada',  d = -50.0,   l = 0.0, type = 1, scale = 2.0, color = { 255, 200, 0, 90 } },
            { id = 'staging',  d = -14.0,   l = 0.0, type = 1, scale = 1.6, color = { 0, 200, 255, 90 } },
            { id = 'largada',  d = 0.0,     l = 0.0, type = 1, scale = 1.6, color = { 0, 255, 120, 110 } },
            { id = 'chegada',  d = 398.26,  l = 0.0, type = 1, scale = 1.8, color = { 255, 60, 60, 110 } },
            { id = 'frenagem', d = 480.0,   l = 0.0, type = 1, scale = 1.4, color = { 255, 120, 0, 70 } },
        },

        -- Props e estrutura do ymap; não duplicar barreiras no builder.
        gates = {},
        edges = {},
        extras = {},

        spawn = { d = -3.0, l = 0.0 },
    },
}

-- Ordem estável de construção (pairs não garante ordem).
TrackOrder = { 'lsia', 'sandy', 'dragclean' }
