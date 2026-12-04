-- ============================================================
--  srv1_hud — configuracao unica do HUD
--
--  Tudo que o jogador pode mudar em jogo (menu I) e salvo em KVP
--  e sobrepoe estes valores na proxima sessao. Aqui ficam os
--  padroes do servidor.
-- ============================================================

Config = {}

-- Tema. `accent` vira a variavel CSS --accent no NUI.
-- `presets` sao as bolinhas do menu.
Config.Theme = {
    accent = '#00E5FF',
    presets = {
        '#00E5FF', -- ciano
        '#6EE7B7', -- verde agua
        '#FFB020', -- ambar
        '#FF4D6D', -- vermelho
        '#A78BFA', -- lilas
    },
}

-- Ritmo da thread unica. Em veiculo o HUD precisa de velocidade
-- mais fresca; a pe, 200 ms e o suficiente e gasta menos CPU.
Config.Tick = {
    idle = 200,
    vehicle = 100,
}

Config.Status = {
    enabled = true,
    lowThreshold = 20, -- abaixo disso a pill pulsa
}

Config.Vehicle = {
    enabled = true,
    unit = 'kmh', -- 'kmh' | 'mph'
    maxSpeed = 240, -- fundo de escala do ponteiro (km/h)
    showFuel = true,
    showEngine = true,
}

Config.Voice = {
    enabled = true,
}

Config.Compass = {
    enabled = true,
    showStreet = true,
    showZone = true,
    streetInterval = 1000, -- ms entre consultas de rua/bairro
}

Config.Minimap = {
    shape = 'square', -- 'square' | 'circle'
    offsetX = 0.0,    -- ajuste fino horizontal, em fracao da tela
}

Config.Menu = {
    key = 'I',
    command = 'hud',
}

-- Sons de interface (NUI, arquivos em html/audio — ver LICENSE.md).
-- `volume` e o multiplicador final (0..1); ligar/desligar por familia.
Config.Sound = {
    enabled = true,
    volume = 0.55,
    buckle = true,    -- afivelar/soltar o cinto (srv1_seatbelt)
    zipper = true,    -- mochila/sacola (inventario do jogador, drop)
    chest = true,     -- bau/caixa (stash, container, prova policial)
    trunk = true,     -- porta-malas/cacamba
    glovebox = true,  -- porta-luvas
    click = true,     -- loja, bancada, inspecao
}
