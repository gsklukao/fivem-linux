-- config/settings.lua — padrões do evento e limites do painel (não gerado).
-- O estado vivo (blips/textos/overrides) fica em data/state.json.

Racewars = Racewars or {}

local center = Racewars.venue.center

Racewars.defaults = {
    -- Unificado: o MESMO ACE do painel da arrancada libera o mapa do evento.
    -- `admin` também vale (ver server/racewars_main.lua).
    adminAce = (Arrancada.permissions and Arrancada.permissions.staff) or 'srv1.arrancada',

    settings = {
        enabled = false, -- preset desligado: staff liga na aba Ajustes do editor
        spawnProps = true,
        spawnPeds = true,
        spawnVehicles = true,
        streamRadius = Racewars.venue.streamRadius,
        unloadRadius = Racewars.venue.unloadRadius,
        spawnBudget = Racewars.venue.spawnBudget,
        pedRadius = 150.0,
    },

    blip = {
        label = 'RaceWars — LSIA',
        sprite = 315,
        color = 1,
        scale = 0.9,
        x = center.x,
        y = center.y,
        z = center.z,
    },

    text = {
        text = 'RACEWARS — LSIA',
        x = center.x,
        y = center.y,
        z = center.z + 5.0,
        range = 50.0,
        size = 0.55,
        r = 255,
        g = 140,
        b = 40,
        a = 255,
    },
}

-- Limites usados na validação do servidor (nunca confiar na NUI).
Racewars.limits = {
    streamRadius = { 100, 1500 },
    unloadRadius = { 120, 2000 },
    spawnBudget = { 1, 100 },
    maxBlips = 40,
    maxTexts = 80,
    maxAddedProps = 400,
    maxAddedPeds = 400,
    maxAddedVehicles = 150,
}
