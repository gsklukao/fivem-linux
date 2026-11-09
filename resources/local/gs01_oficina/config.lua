-- config.lua — dados base e regras do painel da oficina.

Oficina = {
    version = '0.1.0',

    -- Multiplicador de grip por pneu (usado no indice estimado).
    tireGrip = {
        street = 1.00,
        radial = 1.08,
        slick = 1.15,
    },

    -- Mapa de injecao: efeito em potencia e desgaste.
    injection = {
        economy = { label = 'Economia', power = -0.06, wear = 0.80 },
        normal = { label = 'Normal', power = 0.00, wear = 1.00 },
        race = { label = 'Corrida', power = 0.05, wear = 1.25 },
    },

    -- Potencia (hp) e peso (kg) aproximados por modelo. Base para o calculo,
    -- nao e dinamometro real: serve para orientar o jogador.
    vehicles = {
        sultan = { label = 'Karin Sultan', power = 220, weight = 1450, drive = 'AWD', class = 'street' },
        sultanrs = { label = 'Karin Sultan RS', power = 350, weight = 1450, drive = 'AWD', class = 'pro' },
        elegy2 = { label = 'Annis Elegy RH8', power = 250, weight = 1400, drive = 'AWD', class = 'street' },
        banshee = { label = 'Bravado Banshee', power = 300, weight = 1300, drive = 'RWD', class = 'street' },
        jester = { label = 'Dinka Jester', power = 280, weight = 1400, drive = 'RWD', class = 'street' },
        jester3 = { label = 'Dinka Jester RR', power = 320, weight = 1350, drive = 'RWD', class = 'pro' },
        comet2 = { label = 'Pfister Comet', power = 320, weight = 1350, drive = 'RWD', class = 'street' },
        futo = { label = 'Karin Futo', power = 200, weight = 1200, drive = 'RWD', class = 'street' },
        dominator = { label = 'Vapid Dominator', power = 350, weight = 1600, drive = 'RWD', class = 'street' },
        buffalo = { label = 'Bravado Buffalo', power = 300, weight = 1500, drive = 'RWD', class = 'street' },
        tailgater = { label = 'Obey Tailgater', power = 250, weight = 1600, drive = 'RWD', class = 'street' },

        -- Potentes (Pro): estimativas para arrancada.
        adder     = { label = 'Truffade Adder', power = 1000, weight = 1800, drive = 'AWD', class = 'pro' },
        zentorno  = { label = 'Pegassi Zentorno', power = 750, weight = 1500, drive = 'AWD', class = 'pro' },
        t20       = { label = 'Progen T20', power = 700, weight = 1400, drive = 'RWD', class = 'pro' },
        osiris    = { label = 'Pegassi Osiris', power = 700, weight = 1350, drive = 'RWD', class = 'pro' },
        entityxf  = { label = 'Overflod Entity XF', power = 700, weight = 1400, drive = 'AWD', class = 'pro' },
        turismor  = { label = 'Grotti Turismo R', power = 650, weight = 1350, drive = 'RWD', class = 'pro' },
        cheetah   = { label = 'Grotti Cheetah', power = 650, weight = 1300, drive = 'RWD', class = 'pro' },
        infernus  = { label = 'Pegassi Infernus', power = 650, weight = 1400, drive = 'AWD', class = 'pro' },
        vagner    = { label = 'Dewbauchee Vagner', power = 900, weight = 1400, drive = 'RWD', class = 'pro' },
        xa21      = { label = 'Ocelot XA-21', power = 800, weight = 1300, drive = 'AWD', class = 'pro' },
    },

    -- Faixas de ET por classe (referencia para sugestao/balanceamento).
    classTargets = {
        street = { label = 'Street', min = 12.5, max = 14.5 },
        pro    = { label = 'Pro',    min = 10.5, max = 12.5 },
    },

    -- Ajuste fino: cada ponto custa 1 do orcamento; efeitos no calculo.
    tuning = {
        budget = 8,
        keys = {
            ignition     = { label = 'Ignicao',       min = -3, max = 3, power = 0.020, heat = 0.08, desc = 'Avanco de ignicao: potencia x calor.' },
            mixture      = { label = 'Mistura',       min = -3, max = 3, power = 0.015, heat = 0.05, desc = 'Mistura ar/combustivel: potencia x consumo.' },
            boost        = { label = 'Boost',         min = -3, max = 3, power = 0.040, heat = 0.12, desc = 'Pressao do turbo: potencia x confiabilidade.', requiresTurbo = true },
            aeroFront    = { label = 'Aero dianteira', min = -3, max = 3, grip = 0.004, drag = 0.003, desc = 'Downforce x arrasto.' },
            aeroRear     = { label = 'Aero traseira',  min = -3, max = 3, grip = 0.004, drag = 0.003, desc = 'Downforce x arrasto.' },
            rideHeight   = { label = 'Altura',        min = -3, max = 3, grip = 0.002, drag = 0.002, desc = 'Altura do carro: centro de gravidade x arrasto.' },
            camber       = { label = 'Cambagem',      min = -3, max = 3, grip = 0.003, desc = 'Cambagem: curva x reta.' },
            tirePressure = { label = 'Pressao pneu',  min = -3, max = 3, grip = 0.004, desc = 'Pressao: grip x resistencia de rolagem.' },
            gearRatio    = { label = 'Relacao',       min = -3, max = 3, et = 0.003, desc = 'Relacao de cambio: retomada x final.' },
            finalDrive   = { label = 'Diferencial',   min = -3, max = 3, et = 0.003, desc = 'Diferencial: aceleracao x velocidade final.' },
        },
    },

    fallback = { label = 'Veiculo', power = 220, weight = 1500, drive = 'RWD', class = 'street' },

    -- Pecas: preco base + passo por nivel; reparo por % de desgaste.
    parts = {
        engine       = { label = 'Motor',      max = 4, base = 8000,  step = 6000, repair = 120 },
        turbo        = { label = 'Turbo',      max = 1, base = 12000, step = 0,    repair = 180 },
        transmission = { label = 'Cambio',     max = 3, base = 5000,  step = 3500, repair = 90 },
        brakes       = { label = 'Freio',      max = 3, base = 3000,  step = 2000, repair = 60 },
        suspension   = { label = 'Suspensao',  max = 3, base = 3500,  step = 2500, repair = 70 },
        tires        = { label = 'Pneu',       max = 1, base = 0,     step = 0,    repair = 40 },
    },

    -- Desgaste por bateria (%), antes do multiplicador da injecao.
    wearPerRun = {
        engine = 1.2,
        turbo = 0.6,
        transmission = 0.8,
        brakes = 0.4,
        suspension = 0.3,
        tires = 1.0,
    },

    -- Faixas de reputacao (score = corridas + 10*vitorias + 25*recordes).
    reputation = {
        { min = 0,   label = 'Novato' },
        { min = 40,  label = 'Piloto' },
        { min = 120, label = 'Veterano' },
        { min = 300, label = 'Lenda' },
    },

    -- Construcao da oficina pelo dono (props no terreno).
    workshop = {
        radius = 35.0,
        maxProps = 40,
        refund = 0.5,
        catalog = {
            cone    = { label = 'Cone',              model = 'prop_mp_cone_01',    price = 300,  limit = 20 },
            barrier = { label = 'Barreira',          model = 'prop_barrier_work05', price = 1500, limit = 8 },
            light   = { label = 'Luz de pista',      model = 'prop_air_conelight',  price = 1200, limit = 10 },
            table   = { label = 'Bancada',           model = 'prop_table_04',       price = 3000, limit = 4 },
            monitor = { label = 'Monitor',           model = 'prop_monitor_01a',    price = 2500, limit = 4 },
            toolbox = { label = 'Caixa de ferramentas', model = 'prop_toolchest_01', price = 5000, limit = 4 },
            sign    = { label = 'Placa da oficina',  model = 'prop_sign_road_01a',  price = 8000, limit = 1 },
        },
    },

    -- Progressao da oficina: XP sobe com servico; nivel muda estoque e repasse.
    shopLevels = {
        { level = 1, label = 'Bronze',  xp = 0,    maxStock = 12, cut = 0.60 },
        { level = 2, label = 'Prata',   xp = 300,  maxStock = 16, cut = 0.65 },
        { level = 3, label = 'Ouro',    xp = 1000, maxStock = 20, cut = 0.70 },
        { level = 4, label = 'Platina', xp = 2500, maxStock = 24, cut = 0.75 },
    },

    -- Estoque e limites de compra.
    stock = {
        default = 5,
        max = 12,
        restockCost = 1500,
        restockQty = 3,
        dailyUpgrades = 3,
    },

    -- Sessao de dinamometro. `volume` e o audio da NUI (nao obedece o slider
    -- de SFX do jogo); 0 desliga o som do overlay.
    dyno = { cost = 500, volume = 0.55 },

    -- Mercado de carros entre jogadores.
    market = {
        fee = 0.05,
        minPrice = 1000,
        maxPrice = 50000000,
        limit = 20,
    },

    -- Pontos fisicos da oficina (NPC + blip). Ajuste conforme o mapa.
    shops = {
        { id = 'lsia',  label = 'Oficina SRV1 — LSIA',  coords = vec3(-1025.34, -3017.00, 13.95), heading = 0.0, price = 250000, cut = 0.60 },
        { id = 'sandy', label = 'Oficina SRV1 — Sandy', coords = vec3(1757.74, 3296.13, 41.15),  heading = 0.0, price = 180000, cut = 0.60 },
    },
}
