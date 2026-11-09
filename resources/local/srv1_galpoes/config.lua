-- config.lua — galpoes compraveis espalhados pelo mapa.
--
-- door   = ponto de compra/gestao (target). z e aproximado: o cliente acha o
--          chao com GetGroundZFor_3dCoord quando o jogador chega perto.
-- garage = onde o carro aparece ao retirar da garagem.
-- slots  = quantos veiculos o galpao comporta (informativo no painel).
--
-- O preco e fixo por galpao. A venda devolve sellRate do valor pago.

Galpoes = {
    sellRate = 0.60,
    maxPerPlayer = 3,
    blip = { sprite = 475, color = 5, scale = 0.8 },

    spots = {
        {
            id = 'lsia_cargo',
            label = 'Galpao LSIA — Carga Aerea',
            price = 350000,
            slots = 12,
            door = { x = -1080.00, y = -2985.00, z = 13.90, h = 240.0 },
            garage = { x = -1105.00, y = -3000.00, z = 13.90, h = 240.0 },
        },
        {
            id = 'sandy_hangar',
            label = 'Galpao Sandy — Pista Velha',
            price = 220000,
            slots = 8,
            door = { x = 1745.00, y = 3300.00, z = 41.10, h = 190.0 },
            garage = { x = 1728.00, y = 3315.00, z = 41.10, h = 190.0 },
        },
        {
            id = 'grapeseed',
            label = 'Galpao Grapeseed — Celeiro',
            price = 180000,
            slots = 6,
            door = { x = 2116.00, y = 4762.00, z = 42.00, h = 200.0 },
            garage = { x = 2130.00, y = 4775.00, z = 42.00, h = 200.0 },
        },
        {
            id = 'paleto',
            label = 'Galpao Paleto — Docas',
            price = 200000,
            slots = 8,
            door = { x = -270.00, y = 6620.00, z = 7.50, h = 40.0 },
            garage = { x = -285.00, y = 6620.00, z = 7.50, h = 40.0 },
        },
        {
            id = 'elysian',
            label = 'Galpao Elysian — Porto',
            price = 260000,
            slots = 10,
            door = { x = 270.00, y = -2680.00, z = 5.60, h = 180.0 },
            garage = { x = 255.00, y = -2700.00, z = 5.60, h = 180.0 },
        },
        {
            id = 'lamesa',
            label = 'Galpao La Mesa — Oficina',
            price = 240000,
            slots = 8,
            door = { x = 700.00, y = -1060.00, z = 22.00, h = 180.0 },
            garage = { x = 715.00, y = -1075.00, z = 22.00, h = 180.0 },
        },
        {
            id = 'cypress',
            label = 'Galpao Cypress — Deposito',
            price = 230000,
            slots = 8,
            door = { x = 900.00, y = -1580.00, z = 30.50, h = 180.0 },
            garage = { x = 915.00, y = -1595.00, z = 30.50, h = 180.0 },
        },
        {
            id = 'mirrorpark',
            label = 'Galpao Mirror Park — Boxes',
            price = 210000,
            slots = 6,
            door = { x = 1030.00, y = -700.00, z = 57.00, h = 180.0 },
            garage = { x = 1015.00, y = -715.00, z = 57.00, h = 180.0 },
        },
        {
            id = 'vespucci',
            label = 'Galpao Vespucci — Canal',
            price = 250000,
            slots = 8,
            door = { x = -1200.00, y = -1180.00, z = 7.50, h = 200.0 },
            garage = { x = -1215.00, y = -1195.00, z = 7.50, h = 200.0 },
        },
        {
            id = 'harmony',
            label = 'Galpao Harmony — Route 68',
            price = 150000,
            slots = 6,
            door = { x = 520.00, y = 2700.00, z = 42.00, h = 180.0 },
            garage = { x = 535.00, y = 2715.00, z = 42.00, h = 180.0 },
        },
    },
}
