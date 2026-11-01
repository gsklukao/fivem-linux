#!/usr/bin/env lua5.4
-- gen-pontos.lua - gera resources/local/srv1_jobblips/shared/pontos.lua
--
-- Por que existe: a lista de pontos de interacao tem que sair da CONFIG DO
-- RESOURCE DONO, nao da cabeca de quem escreve. Na F4f um ponto "Delegacia -
-- Atendimento" foi inventado e o jogador foi parar num blip sem interacao.
-- Agora todo ponto e lido do arquivo real:
--
--   qbx_police/config/shared.lua      -> duty, garagem, impound, heli, lixo, digitais
--   qbx_garages/config/server.lua     -> accessPoints das garagens publicas
--   qbx_cityhall/config/shared.lua    -> prefeitura
--   qbx_vehicleshop/config/shared.lua -> PDM, Marina, Air Shop
--   illenium-appearance/shared/config -> lojas, barbearias, tatuagem, cirurgiao
--   ox_inventory/data/shops.lua       -> balcoes (arsenal, medicina, 24/7...)
--   ox_inventory/data/stashes.lua     -> armarios pessoais
--
-- Uso:
--   lua5.4 scripts/gen-pontos.lua                 # usa /opt/fivem/server-data/resources
--   lua5.4 scripts/gen-pontos.lua <resources>     # outro caminho
--
-- Remocao: apagar este arquivo e shared/pontos.lua; o resource continua
-- funcionando com a lista vazia (nao desenha nada).
--
-- TODO PRODUCAO: rodar este gerador dentro do pipeline (scripts/fase-check.sh)
-- para avisar quando a config de um resource mudar e a lista ficar velha.

local BASE = arg[1] or '/opt/fivem/server-data/resources'
local DEST = arg[2] or 'resources/local/srv1_jobblips/shared/pontos.lua'

-- ------------------------------------------------------------------ sandbox
-- Os configs usam vec3/vec4/vector3/vector4 e enums que o FiveM injeta.
local function makeEnv()
    local env = setmetatable({}, { __index = _G })
    local function v(x, y, z, w)
        return { x = x or 0.0, y = y or 0.0, z = z or 0.0, w = w }
    end
    env.vec3 = function(x, y, z) return v(x, y, z) end
    env.vec4 = function(x, y, z, w) return v(x, y, z, w) end
    env.vector2 = function(x, y) return v(x, y) end
    env.vector3 = env.vec3
    env.vector4 = env.vec4
    env.shared = { police = 'police' }
    env.VehicleType = { CAR = 'car', AIR = 'air', SEA = 'sea', ALL = 'all' }
    env.VehicleState = { OUT = 0, GARAGED = 1, IMPOUNDED = 2 }
    env.GarageType = { DEPOT = 'depot' }
    return env
end

--- Carrega um config Lua do FiveM em sandbox. O acento grave (`hash`) do
--- FiveM nao existe no Lua 5.4, entao vira string antes de compilar.
local function loadcfg(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('a')
    f:close()
    src = src:gsub('`([^`]*)`', function(s) return string.format('%q', s) end)
    local env = makeEnv()
    local chunk, err = load(src, '@' .. path, 't', env)
    if not chunk then error(path .. ': ' .. tostring(err)) end
    local ok, res = pcall(chunk)
    if not ok then error(path .. ': ' .. tostring(res)) end
    -- Alguns configs (illenium) escrevem em `Config` global e nao retornam.
    return res or env.Config
end

-- ------------------------------------------------------------------- helpers
local pontos = { publicos = {}, jobs = {} }
local servico = {}
local vistos = {}

local function add(onde, categoria, label, c, opts)
    opts = opts or {}
    local key = string.format('%s|%.1f|%.1f|%.1f', categoria, c.x, c.y, c.z)
    if vistos[key] then return end
    vistos[key] = true

    local item = {
        categoria = categoria,
        label = label,
        coords = c,
        semBlip = opts.semBlip or false,
        semMarker = opts.semMarker or false,
    }

    if onde then
        pontos.jobs[onde] = pontos.jobs[onde] or {}
        table.insert(pontos.jobs[onde], item)
    else
        table.insert(pontos.publicos, item)
    end
end

-- ------------------------------------------------------------------- destiny
local function repo(path) return BASE .. '/' .. path end

-- ------------------------------------------------------------------ police
local police = loadcfg(repo('[qbox]/qbx_police/config/shared.lua'))
local loc = police.locations or {}

for i, c in ipairs(loc.duty or {}) do
    add('police', 'ponto', 'Bater Ponto / Servico', c)
    servico.police = servico.police or c
    if i == 1 then servico.police = c end
end
for _, c in ipairs(loc.vehicle or {}) do
    add('police', 'garagem', 'Garagem Policial', c)
end
for _, c in ipairs(loc.impound or {}) do
    add('police', 'apreensao', 'Apreensao / Impound', c)
end
for _, c in ipairs(loc.helicopter or {}) do
    add('police', 'heli', 'Helicoptero Policial', c)
end
for _, c in ipairs(loc.trash or {}) do
    add('police', 'lixeira', 'Lixeira', c, { semBlip = true })
end
for _, c in ipairs(loc.fingerprint or {}) do
    add('police', 'digitais', 'Impressao Digital', c, { semBlip = true })
end

-- ------------------------------------------------------ garagens publicas
local garagens = loadcfg(repo('[qbox]/qbx_garages/config/server.lua'))
for _, g in pairs(garagens.garages or {}) do
    -- Garagem com `groups` (policia, ballas, cartel...) nao e publica: o texto
    -- no mundo entregaria o ponto para quem nao tem acesso. As de job saem
    -- das configs do proprio job (qbx_police, etc.).
    for _, ap in ipairs(g.accessPoints or {}) do
        if ap.coords and not g.groups then
            -- qbx_garages ja desenha o cone vermelho e o blip: aqui so o texto.
            add(nil, 'garagem', g.label or 'Garagem', ap.coords, { semBlip = true, semMarker = true })
        end
    end
end

-- --------------------------------------------------------------- prefeitura
local cityhall = loadcfg(repo('[qbox]/qbx_cityhall/config/shared.lua'))
for _, c in ipairs((cityhall.cityhalls or {})) do
    if c.coords then
        add(nil, 'prefeitura', 'Prefeitura', c.coords, { semBlip = true })
    end
end

-- ------------------------------------------------------------ lojas de carro
local veiculos = loadcfg(repo('[qbox]/qbx_vehicleshop/config/shared.lua'))
for _, shop in pairs(veiculos.shops or {}) do
    local blip = shop.blip
    if blip and blip.coords then
        add(nil, 'veiculos', blip.label or 'Loja de Veiculos', blip.coords, { semBlip = true })
    end
end

-- ---------------------------------------------------------------- illenium
local aparencia = loadcfg(repo('[illenium]/illenium-appearance/shared/config.lua'))
local tipoRoupa = {
    clothing = { cat = 'roupa',      label = 'Loja de Roupas' },
    barber   = { cat = 'barbearia',  label = 'Barbearia' },
    tattoo   = { cat = 'tatuagem',   label = 'Estudio de Tatuagem' },
    surgeon  = { cat = 'cirurgia',   label = 'Cirurgiao Plastico' },
}
for _, loja in ipairs(aparencia.Stores or {}) do
    local t = tipoRoupa[loja.type]
    if t and loja.coords then
        add(nil, t.cat, t.label, loja.coords, { semBlip = true })
    end
end
for _, sala in ipairs(aparencia.ClothingRooms or {}) do
    if sala.job and sala.coords then
        add(sala.job, 'roupaServico', 'Roupas do Emprego', sala.coords, { semBlip = true })
    end
end

-- ------------------------------------------------------------- ox_inventory
local nomesLoja = {
    General = 'Loja 24/7',
    Liquor = 'Loja de Bebidas',
    YouTool = 'YouTool (Ferramentas)',
    Ammunation = 'Ammunation',
    -- BlackMarketArms fica de fora de proposito: o shop esta sem `targets` na
    -- config (nao tem interacao) e nao deve ser sinalizado no mapa.
}
local lojasJob = {
    PoliceArmoury = { job = 'police',    cat = 'arsenal',  label = 'Arsenal / Municoes' },
    Medicine      = { job = 'ambulance', cat = 'medicina', label = 'Balcao de Medicina' },
}

local shops = loadcfg(repo('[ox]/ox_inventory/data/shops.lua'))
for key, shop in pairs(shops) do
    local alvo = lojasJob[key]
    local coords = {}

    -- Com inventory:target "true" o ox_inventory usa `targets` (loc); `locations`
    -- fica de reserva. O alvo e a caixa que o jogador realmente acessa.
    for _, t in ipairs(shop.targets or {}) do
        if t.loc then coords[#coords + 1] = t.loc end
    end
    if #coords == 0 then
        for _, c in ipairs(shop.locations or {}) do coords[#coords + 1] = c end
    end

    for _, c in ipairs(coords) do
        if alvo then
            add(alvo.job, alvo.cat, alvo.label, c, { semBlip = true })
        elseif nomesLoja[key] then
            add(nil, 'loja', nomesLoja[key], c, { semBlip = true, semMarker = true })
        end
    end
end

local stashes = loadcfg(repo('[ox]/ox_inventory/data/stashes.lua'))
local armarios = {
    policelocker = { job = 'police',    label = 'Armario Pessoal' },
    emslocker    = { job = 'ambulance', label = 'Armario Pessoal' },
}
for _, s in ipairs(stashes) do
    local a = armarios[s.name]
    local c = s.target and s.target.loc
    if a and c then
        add(a.job, 'armario', a.label, c, { semBlip = true })
    end
end

-- --------------------------------------------------------------------- saida
local function num(v)
    if v == 0 then return '0.0' end
    local s = string.format('%.3f', v)
    s = s:gsub('0+$', ''):gsub('%.$', '.0')
    return s
end

local function quote(s)
    return "'" .. tostring(s):gsub("'", "\\'") .. "'"
end

local function ordenar(lista)
    table.sort(lista, function(a, b)
        if a.categoria ~= b.categoria then return a.categoria < b.categoria end
        if a.label ~= b.label then return a.label < b.label end
        if a.coords.x ~= b.coords.x then return a.coords.x < b.coords.x end
        return a.coords.y < b.coords.y
    end)
end

local total = #pontos.publicos
ordenar(pontos.publicos)

local jobsOrd = {}
for job, lista in pairs(pontos.jobs) do
    ordenar(lista)
    jobsOrd[#jobsOrd + 1] = job
    total = total + #lista
end
table.sort(jobsOrd)

local out = {}
out[#out + 1] = '-- GERADO POR scripts/gen-pontos.lua - NAO EDITAR A MAO.'
out[#out + 1] = '--'
out[#out + 1] = '-- Fonte: config dos resources donos (qbx_police, qbx_garages, qbx_cityhall,'
out[#out + 1] = '-- qbx_vehicleshop, illenium-appearance, ox_inventory). Rode o gerador de novo'
out[#out + 1] = '-- depois de mudar qualquer uma dessas configs.'
out[#out + 1] = '--'
out[#out + 1] = ('-- %d ponto(s) no total (%d publico(s)).'):format(total, #pontos.publicos)
out[#out + 1] = ''
out[#out + 1] = 'PontosGerados = {'
out[#out + 1] = '    publicos = {'

for _, p in ipairs(pontos.publicos) do
    local flags = ''
    if p.semBlip then flags = flags .. ', semBlip = true' end
    if p.semMarker then flags = flags .. ', semMarker = true' end
    out[#out + 1] = ("        { categoria = %s, label = %s, coords = vec3(%s, %s, %s)%s },"):format(
        quote(p.categoria), quote(p.label), num(p.coords.x), num(p.coords.y), num(p.coords.z), flags)
end

out[#out + 1] = '    },'
out[#out + 1] = '    jobs = {'
for _, job in ipairs(jobsOrd) do
    out[#out + 1] = ('        [%s] = {'):format(quote(job))
    for _, p in ipairs(pontos.jobs[job]) do
        local flags = ''
        if p.semBlip then flags = flags .. ', semBlip = true' end
        if p.semMarker then flags = flags .. ', semMarker = true' end
        out[#out + 1] = ("            { categoria = %s, label = %s, coords = vec3(%s, %s, %s)%s },"):format(
            quote(p.categoria), quote(p.label), num(p.coords.x), num(p.coords.y), num(p.coords.z), flags)
    end
    out[#out + 1] = '        },'
end
out[#out + 1] = '    },'
out[#out + 1] = '    -- Ponto de bater ponto por job (usado no aviso de "precisa bater ponto").'
out[#out + 1] = '    servico = {'
for _, job in ipairs(jobsOrd) do
    local c = servico[job]
    if c then
        out[#out + 1] = ('        [%s] = vec3(%s, %s, %s),'):format(quote(job), num(c.x), num(c.y), num(c.z))
    end
end
out[#out + 1] = '    },'
out[#out + 1] = '}'
out[#out + 1] = ''

local f = assert(io.open(DEST, 'wb'))
f:write(table.concat(out, '\n'))
f:close()

print(('gerado %s: %d ponto(s) (%d publico(s), %d job(s))'):format(DEST, total, #pontos.publicos, #jobsOrd))
for _, job in ipairs(jobsOrd) do
    print(('  job %-10s %d ponto(s)'):format(job, #pontos.jobs[job]))
end
