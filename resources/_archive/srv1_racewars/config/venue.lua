-- GERADO por scripts/gen-racewars.py — nao editar a mao.
-- Centro do evento (bbox dos props) e raio que cobre todo o mapa.

Racewars = Racewars or {}

Racewars.venue = {
    label = 'RaceWars — LSIA',
    center = vec3(-1071.08, -2950.39, 12.95),
    heading = 0.0,
    bounds = { minX = -1310.6, maxX = -922.4, minY = -3284.4, maxY = -2775.2 },
    streamRadius = 400.0,   -- props/peds/carros nascem a esta distancia
    unloadRadius = 460.0,   -- e sao apagados acima disto (histerese)
    spawnBudget = 8,        -- entidades criadas por tick (evita hitch)
}
