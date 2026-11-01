Config = {}

-- ============================================================
--  Pontos de interesse (blips + marker 3D + texto no mundo)
--
--  1.3.0: TODO ponto de interacao recebe um cone invertido
--  (MarkerTypeUpsideDownCone = 0) e o nome em texto 3D visivel de longe.
--  Antes o jogador tinha que chegar a 1,2 m para o textUI do resource dono
--  aparecer, e o ponto de "bater ponto" era quase impossivel de achar.
--
--  A lista real vem de shared/pontos.lua, gerada por scripts/gen-pontos.lua
--  a partir da config dos resources donos (qbx_police, qbx_garages,
--  qbx_cityhall, qbx_vehicleshop, illenium-appearance, ox_inventory).
--  O que esta aqui e o ajuste fino:
--    - Config.Pontos: pontos que nenhum resource dono declara (hospital) e
--      um fallback curto caso shared/pontos.lua seja removido;
--    - Config.Jobs: nome/cor/blip dos jobs e os jobs que nao tem resource
--      proprio (mecanico, taxi, onibus...).
--  shared/merge.lua junta as duas listas sem duplicar coordenada.
-- ============================================================

-- Tipo do DrawMarker. 0 = MarkerTypeUpsideDownCone (cone invertido).
-- Trocar aqui muda todos os pontos de uma vez.
Config.MarkerType = 0

-- Presets visuais por tipo de ponto. `color` = { r, g, b, alpha } (0-255).
-- `type` e opcional: sem ele vale Config.MarkerType.
Config.MarkerPresets = {
    servico   = { scale = vec3(0.9, 0.9, 1.1), color = { 255, 255, 255, 220 } },
    vestiario = { scale = vec3(0.9, 0.9, 1.1), color = { 0, 200, 255, 220 } },
    garagem   = { scale = vec3(1.2, 1.2, 1.4), color = { 0, 255, 120, 220 } },
    loja      = { scale = vec3(1.2, 1.2, 1.4), color = { 255, 200, 0, 220 } },
    roupa     = { scale = vec3(0.9, 0.9, 1.1), color = { 180, 80, 255, 220 } },
    arma      = { scale = vec3(0.9, 0.9, 1.1), color = { 255, 80, 80, 220 } },
    apreensao = { scale = vec3(1.2, 1.2, 1.4), color = { 255, 130, 0, 220 } },
}

-- Distancias (metros) e ajustes de desenho.
Config.ShowMarkerDistance = 40.0   -- marker aparece
Config.DrawTextDistance   = 30.0   -- nome flutuante aparece (some com fade)
Config.MarkerZOffset      = 1.5    -- altura da ponta do cone acima do chao
Config.TextHeight         = 2.9    -- altura do texto acima do chao
Config.TextScale          = 0.40   -- tamanho do texto 3D
Config.TextFont           = 4      -- fonte do GTA (4 = condensada)
Config.TextColor          = { 255, 255, 255, 255 }
Config.BlipCheckInterval  = 15000  -- recria blip que sumiu (ms)
Config.BlipShortRange     = true   -- blip so aparece quando o jogador esta perto
Config.Debug              = false  -- true = escreve no F8 quantos pontos/blips criou (deixe false em producao)

-- ============================================================
--  Pontos publicos que NAO saem de config de resource nenhum.
--  `semBlip = true` quando outro resource ja cria o icone no mapa.
--  sprite = icone do mapa; tipo = cor/altura do marker 3D.
-- ============================================================
Config.Pontos = {
    -- Hospital: nao existe resource de EMS no ar, entao o blip e daqui.
    { label = 'Hospital Pillbox', tipo = 'servico', coords = vec3(298.61, -584.17, 43.26), sprite = 61, color = 1 },

    -- Fallback dos pontos principais (shared/pontos.lua ja traz todos; o
    -- merge remove coordenada repetida). Serve se o arquivo gerado sumir.
    { label = 'Garagem Pillbox',     tipo = 'garagem', coords = vec3(218.66, -804.08, 30.75),   sprite = 357, color = 2, semBlip = true },
    { label = 'Garagem Motel',       tipo = 'garagem', coords = vec3(275.58, -344.74, 45.17),   sprite = 357, color = 2, semBlip = true },
    { label = 'Garagem Aeroporto',   tipo = 'garagem', coords = vec3(-796.07, -2023.26, 9.17),  sprite = 357, color = 2, semBlip = true },
    { label = 'Garagem Praia',       tipo = 'garagem', coords = vec3(-1184.21, -1509.65, 4.65), sprite = 357, color = 2, semBlip = true },
    { label = 'PDM - Loja de Carros', tipo = 'loja',   coords = vec3(-45.67, -1098.34, 26.42),  sprite = 326, color = 5, semBlip = true },
    { label = 'Prefeitura',          tipo = 'servico', coords = vec3(-265.0, -963.6, 31.2),     sprite = 1,   color = 3, semBlip = true },
}

-- ============================================================
--  Pontos por job (so quem tem o job ve)
-- ============================================================
Config.Jobs = {
    ['police'] = {
        enabled = true,
        label = 'LSPD',
        blipSprite = 60,
        blipColor = 29,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            -- Nomes curados; o merge completa com os 15 pontos reais do
            -- qbx_police/config/shared.lua (duty, garage, impound, heli,
            -- lixeira, digitais, armario, roupa de servico).
            { coords = vec3(440.085, -974.924, 30.689), label = 'Bater Ponto / Servico', tipo = 'servico',   sprite = 366, color = 29 },
            { coords = vec3(454.91, -990.89, 30.69),    label = 'Vestiario / Armario',   tipo = 'vestiario', sprite = 366, color = 29 },
            { coords = vec3(452.0, -996.0, 26.0),       label = 'Garagem Policial',      tipo = 'garagem',   sprite = 357, color = 29 },
            { coords = vec3(463.0, -1019.0, 28.0),      label = 'Garagem Policial',      tipo = 'garagem',   sprite = 357, color = 29 },
            { coords = vec3(449.168, -981.325, 43.691), label = 'Helicoptero Policial',  tipo = 'garagem',   sprite = 43,  color = 29 },
            { coords = vec3(436.68, -1007.42, 27.32),   label = 'Apreensao / Impound',   tipo = 'apreensao', sprite = 68,  color = 29 },
            { coords = vec3(453.21, -980.03, 30.68),    label = 'Arsenal / Municoes',    tipo = 'arma',      sprite = 110, color = 29, semBlip = true },
        }
    },
    ['ambulance'] = {
        enabled = true,
        label = 'EMS',
        blipSprite = 61,
        blipColor = 1,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(298.61, -584.17, 43.26), label = 'Pillbox - Servico', tipo = 'servico',   sprite = 61,  color = 1 },
            { coords = vec3(327.19, -601.85, 43.29), label = 'Garagem EMS',       tipo = 'garagem',   sprite = 357, color = 1 },
            { coords = vec3(360.0, -585.0, 28.82),   label = 'Heliponto',         tipo = 'servico',   sprite = 43,  color = 1 },
        }
    },
    ['mechanic'] = {
        enabled = true,
        label = 'Mecanica',
        blipSprite = 446,
        blipColor = 17,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(-356.04, -134.46, 39.01), label = 'LS Customs - Servico', tipo = 'servico', sprite = 446, color = 17 },
            { coords = vec3(-211.0, -1324.0, 30.89),  label = 'Bennys - Servico',     tipo = 'servico', sprite = 446, color = 17 },
        }
    },
    ['tow'] = {
        enabled = true,
        label = 'Guincho',
        blipSprite = 68,
        blipColor = 17,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(409.65, -1623.0, 29.29), label = 'Impound / Guincho', tipo = 'apreensao', sprite = 68, color = 17 },
        }
    },
    ['taxi'] = {
        enabled = true,
        label = 'Taxi',
        blipSprite = 198,
        blipColor = 46,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(909.5, -175.5, 74.28), label = 'Downtown Cab - Servico', tipo = 'servico', sprite = 198, color = 46 },
        }
    },
    ['bus'] = {
        enabled = true,
        label = 'Onibus',
        blipSprite = 513,
        blipColor = 5,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(462.0, -606.0, 28.5), label = 'Terminal - Servico', tipo = 'servico', sprite = 513, color = 5 },
        }
    },
    ['trucker'] = {
        enabled = true,
        label = 'Caminhoneiro',
        blipSprite = 477,
        blipColor = 25,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(120.0, -3007.0, 7.04), label = 'Logistica - Servico', tipo = 'servico', sprite = 477, color = 25 },
        }
    },
    ['garbage'] = {
        enabled = true,
        label = 'Lixo',
        blipSprite = 318,
        blipColor = 25,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(-321.0, -1545.0, 31.02), label = 'Garagem de Lixo - Servico', tipo = 'garagem', sprite = 318, color = 25 },
        }
    },
    ['reporter'] = {
        enabled = true,
        label = 'Reporter',
        blipSprite = 184,
        blipColor = 4,
        blipScale = 0.8,
        blipShortRange = true,
        showBlips = true,
        showMarkers = true,
        locations = {
            { coords = vec3(-597.0, -929.0, 23.86), label = 'Weazel News - Servico', tipo = 'servico', sprite = 184, color = 4 },
        }
    },
}
