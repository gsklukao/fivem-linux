-- shared/merge.lua - junta a lista GERADA (shared/pontos.lua) no Config.
--
-- Roda depois de shared/config.lua e shared/pontos.lua (ordem do fxmanifest).
-- Regras:
--   * o que esta escrito a mao em Config.Pontos/Config.Jobs tem prioridade:
--     se a coordenada ja existe (ate 0,5 m), o ponto gerado e descartado;
--   * ponto gerado nunca ganha blip proprio: os blips sao curados no config
--     manual e no resource dono (qbx_garages, illenium-appearance...). O que
--     o gerado acrescenta e o marker 3D + texto no mundo;
--   * quando o resource dono ja desenha o marker (garagem/heli), o ponto
--     gerado entra com semMarker = true: so o texto 3D, sem cone duplicado;
--   * job que nao existe em Config.Jobs fica de fora (nao inventa job).
--
-- Nada aqui le dado de jogador: e so lista de coordenada (ADR-001).

if type(PontosGerados) ~= 'table' then return end

Config.Pontos = Config.Pontos or {}
Config.Jobs = Config.Jobs or {}

-- categoria do gerador -> tipo do Config.MarkerPresets
local TIPO = {
    ponto = 'servico', servico = 'servico', prefeitura = 'servico',
    cirurgia = 'servico', lixeira = 'servico', digitais = 'servico',
    medicina = 'servico',
    garagem = 'garagem', heli = 'garagem',
    loja = 'loja', veiculos = 'loja',
    roupa = 'roupa', barbearia = 'roupa', tatuagem = 'roupa',
    vestiario = 'vestiario', armario = 'vestiario', roupaServico = 'vestiario',
    arma = 'arma', arsenal = 'arma',
    apreensao = 'apreensao',
}

local function perto(a, b)
    return math.abs(a.x - b.x) < 0.5
        and math.abs(a.y - b.y) < 0.5
        and math.abs(a.z - b.z) < 0.5
end

local function jaExiste(lista, coords)
    for i = 1, #lista do
        local p = lista[i]
        if p and p.coords and perto(p.coords, coords) then return true end
    end
    return false
end

-- Categorias em que o resource dono JA desenha o marker no chao. O gerado
-- entra so com o nome 3D (semMarker): dois cones no mesmo ponto confundem.
local DONO_DESENHA_MARKER = {
    garagem = true, heli = true,
}

local function novo(p, semBlip)
    local tipo = TIPO[p.categoria] or 'servico'
    return {
        label = p.label or 'Ponto',
        tipo = tipo,
        coords = p.coords,
        semBlip = semBlip or p.semBlip or false,
        semMarker = p.semMarker or DONO_DESENHA_MARKER[p.categoria] or false,
    }
end

-- ------------------------------------------------------------- publicos
for _, p in ipairs(PontosGerados.publicos or {}) do
    if p.coords and not jaExiste(Config.Pontos, p.coords) then
        Config.Pontos[#Config.Pontos + 1] = novo(p)
    end
end

-- ----------------------------------------------------------------- jobs
for job, lista in pairs(PontosGerados.jobs or {}) do
    local cfg = Config.Jobs[job]
    if cfg and cfg.enabled then
        cfg.locations = cfg.locations or {}
        for _, p in ipairs(lista) do
            if p.coords and not jaExiste(cfg.locations, p.coords) then
                cfg.locations[#cfg.locations + 1] = novo(p, true)
            end
        end
    end
end
