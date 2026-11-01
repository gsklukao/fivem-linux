Config = {}

-- Comando de chat que revela/esconde o ponto (e libera a compra).
Config.Comando = 'ilegal'

-- Mercado Negro.
--
-- A coordenada e a mesma do `BlackMarketArms` em
-- ox_inventory/data/shops.lua. O shop NAO tem `targets` de proposito
-- (patch patches/ox_inventory-f4g-shops.patch): quem cria a interacao e este
-- resource, e so depois do /ilegal. Sem isso a loja ficava invisivel e sem
-- menu (targets vazio = o ox_inventory nao cria zona nenhuma).
Config.MercadoNegro = {
    loja = 'BlackMarketArms', -- chave em ox_inventory/data/shops.lua
    id = 1,                   -- indice em `locations`
    label = 'Mercado Negro',
    coords = vec3(309.09, -913.75, 56.46),

    marker = { type = 0, scale = vec3(1.0, 1.0, 1.2), color = { 255, 40, 40, 220 } },
    markerZOffset = 1.5,
    textHeight = 2.9,
    textScale = 0.42,

    markerDistance = 60.0,   -- cone aparece
    textDistance = 45.0,     -- nome flutuante aparece
    interagirDistance = 3.0, -- distancia para o [E] abrir a loja
}

-- Quem nao pode usar o /ilegal (validado no SERVIDOR, ADR-001).
-- `type` vem de qbx_core/shared/jobs.lua (leo = policia).
Config.TiposBloqueados = { 'leo' }
Config.JobsBloqueados = { 'police' }
