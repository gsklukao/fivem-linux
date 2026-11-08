-- config.lua — regras do nucleo da arrancada (compartilhado client/server).

Arrancada = {
    version = '0.1.0',

    -- ids válidos (precisam existir no servidor_arrancada_maps)
    tracks = { 'lsia', 'sandy' },

    modes = {
        solo = { label = 'Solo (time attack)', bracket = false, points = true },
        duel = { label = '1x1 (eliminatória)', bracket = true,  points = true },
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

    permissions = {
        staff = 'srv1.arrancada',
    },
}

function Arrancada.greenDelay()
    return Arrancada.tree.pre + (Arrancada.tree.amber * Arrancada.tree.ambers)
end
