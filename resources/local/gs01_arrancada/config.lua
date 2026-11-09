-- config.lua — regras do nucleo da arrancada (compartilhado client/server).

Arrancada = {
    version = '0.13.1',

    -- ids válidos (precisam existir em config/tracks.lua)
    tracks = { 'lsia', 'sandy', 'dragclean' },

    modes = {
        solo = { label = 'Solo (time attack)', bracket = false, points = true },
        duel = { label = '1x1 (eliminatória)', bracket = true,  points = true },
        dupla = { label = 'Dupla eliminação', bracket = true,  points = true },
        test = { label = 'Test & tune',        bracket = false, points = false },
    },

    classes = {
        livre  = { label = 'Livre' },
        street = { label = 'Street' },
        pro    = { label = 'Pro' },
    },

    -- árvore: verde em pre + amber * ambers
    tree = {
        pre = 2500,
        amber = 500,
        ambers = 3,
    },

    timing = {
        poll = 25,        -- ms entre amostras
        startLine = 1.0,  -- metros após a origem para considerar saída
        maxRun = 30.0,    -- segundos até DNF
        maxRt = 5.0,
    },

    points = {
        participation = 10,
        win = 25,
        loss = 5,
        record = 10,
    },

    limits = {
        maxEntries = 64,
    },

    -- Corrida rapida (marker + E): treino solo e duelo, sem evento/chave/aposta.
    quick = {
        enabled = true,
        cooldown = 20,          -- segundos entre corridas do mesmo jogador
        radius = 250.0,         -- metros: precisa estar perto da pista
        maxDuelDistance = 15.0, -- metros para achar o desafiado

        -- 'any' = qualquer veiculo | 'list' = so os modelos de vehicleList.
        vehicles = 'any',
        vehicleList = {
            -- Listas do repo exemplo/vrp-racing (Recommended / NotRecommended).
            'dominatorasp', 'buffalostx', 'arbitergt', 'gauntlet4', 'impaler',
            'dominator7', 'vigero2', 'clique', 'dominator6', 'ruiner4',
            'yosemite2', 'vamos', 'sabregt2', 'slamvan3', 'tampa', 'phoenix',
            'gauntlet', 'dominator', 'sabregt', 'buccaneer', 'vigero',
            'gauntlet3', 'gauntlet5', 'tulip2',
            'chino', 'stalion', 'ruiner', 'blade', 'faction', 'picador',
            'moonbeam2', 'ratloader2', 'slamvan', 'ellie', 'deviant',
            'coquette3', 'nightshade', 'faction3', 'dominator3', 'tulip',
        },
    },

    -- Apostas: escrow no servidor, odds fixas 2.00, taxa da casa sobre o prêmio.
    bets = {
        enabled = true,
        min = 100,
        max = 10000,
        rake = 0.10,
    },

    -- NPCs de operação (client-side, locais). d/l são relativos ao eixo da pista.
    npcs = {
        { id = 'lsia_ticket',    track = 'lsia',  role = 'ticket',    label = 'Bilheteria', model = 's_m_m_autoshop_01', d = -55.0, l = 10.0,  face = 180.0 },
        { id = 'lsia_bookie',    track = 'lsia',  role = 'bookie',    label = 'Apostas',    model = 'a_m_y_business_01', d = -50.0, l = -11.0, face = 0.0 },
        { id = 'lsia_cashier',   track = 'lsia',  role = 'cashier',   label = 'Caixa',      model = 'a_m_m_business_01', d = -45.0, l = 11.0,  face = 180.0 },
        { id = 'lsia_inspector', track = 'lsia',  role = 'inspector', label = 'Vistoria',   model = 's_m_m_autoshop_02', d = -40.0, l = -10.0, face = 0.0 },

        { id = 'sandy_ticket',    track = 'sandy', role = 'ticket',    label = 'Bilheteria', model = 's_m_m_autoshop_01', d = -45.0, l = 9.0,   face = 180.0 },
        { id = 'sandy_bookie',    track = 'sandy', role = 'bookie',    label = 'Apostas',    model = 'a_m_y_business_01', d = -40.0, l = -10.0, face = 0.0 },
        { id = 'sandy_cashier',   track = 'sandy', role = 'cashier',   label = 'Caixa',      model = 'a_m_m_business_01', d = -35.0, l = 10.0,  face = 180.0 },
        { id = 'sandy_inspector', track = 'sandy', role = 'inspector', label = 'Vistoria',   model = 's_m_m_autoshop_02', d = -30.0, l = -9.0,  face = 0.0 },
    },

    -- Posto de controle (mesa + monitor) que abre o painel.
    panels = {
        { id = 'lsia_panel',  track = 'lsia',  d = -68.0, l = 14.0, face = 180.0 },
        { id = 'sandy_panel', track = 'sandy', d = -58.0, l = 12.0, face = 180.0 },
    },

    -- Presets automaticos do mundo. Tudo desligado por padrao: o staff cria
    -- NPCs, blips, marcadores e props pelo painel (/arr), na posicao que quiser.
    -- O sistema de corrida em si nao depende de nenhum destes presets.
    presets = {
        npcs = false,     -- NPCs de operacao do config
        panels = false,   -- posto (mesa + monitor) que abre o painel
        markers = false,  -- marcadores de pista do config (largada/chegada/frenagem)
        blips = false,    -- blip de pista sem posicao salva em data/blips.json
        props = false,    -- props de pista (gates/edges/extras) no start
        racewars = false, -- props/peds/veiculos do mapa do evento no start
    },

    permissions = {
        staff = 'srv1.arrancada',
    },
}

function Arrancada.greenDelay()
    return Arrancada.tree.pre + (Arrancada.tree.amber * Arrancada.tree.ambers)
end
