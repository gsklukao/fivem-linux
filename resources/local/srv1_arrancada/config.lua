-- config.lua — regras do nucleo da arrancada (compartilhado client/server).

Arrancada = {
    version = '0.11.0',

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

    permissions = {
        staff = 'srv1.arrancada',
    },
}

function Arrancada.greenDelay()
    return Arrancada.tree.pre + (Arrancada.tree.amber * Arrancada.tree.ambers)
end
