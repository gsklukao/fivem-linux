-- srv1_jobblips 1.3.0 - cone invertido + texto 3D em todos os pontos
--
-- Regra do projeto (regra-cliente-servidor.md / ADR-001): este resource e
-- 100% client-side e so DESENHA. Nao le dado do jogador, nao grava nada e
-- nao confia em nada do cliente: os pontos vem do config (shared) e o job
-- vem do QBX.PlayerData, que o servidor preenche.
--
-- O que mudou na 1.3.0:
--   - marker = MarkerTypeUpsideDownCone (0) em TODOS os pontos, flutuando
--     acima do chao. Antes era cilindro (1) colado no piso;
--   - texto 3D visivel de ate 30 m (era 18 m) com fade no fim da distancia,
--     para o jogador achar o ponto de longe em vez de procurar o textUI que
--     so aparecia a 1,2 m;
--   - a lista de pontos vem de shared/pontos.lua (gerada por
--     scripts/gen-pontos.lua a partir da config dos resources donos), o que
--     cobre garagem, loja, roupa, barbearia, tatuagem, prefeitura, policia,
--     hospital, arsenal, armario, impound, helicoptero, lixeira e digitais;
--   - blip continua de curto alcance e sem duplicar o icone do resource dono.

local publicPoints = {}
local jobPoints = {}
local jobName = nil

local blipsPublicos = {}
local blipsJob = {}

-- ------------------------------------------------------------------ helpers
local function keyOf(p)
    return ('%s|%.1f|%.1f|%.1f'):format(p.label, p.coords.x, p.coords.y, p.coords.z)
end

--- Normaliza um ponto: aplica os defaults do job (sprite/cor/escala).
local function normalize(list, defaults)
    local out = {}
    for i = 1, #list do
        local p = list[i]
        if p and p.coords then
            out[#out + 1] = {
                label = p.label or (defaults and defaults.label) or 'Ponto',
                tipo = p.tipo or 'servico',
                coords = p.coords,
                sprite = p.sprite or (defaults and defaults.blipSprite) or 1,
                color = p.color or (defaults and defaults.blipColor) or 0,
                scale = p.scale or (defaults and defaults.blipScale) or 0.8,
                semBlip = p.semBlip or false,
                semMarker = p.semMarker or false,
            }
        end
    end
    return out
end

local function createBlip(p)
    local blip = AddBlipForCoord(p.coords.x, p.coords.y, p.coords.z)
    SetBlipSprite(blip, p.sprite)
    SetBlipColour(blip, p.color)
    SetBlipScale(blip, p.scale)
    -- Curto alcance: o blip so aparece no mapa quando o jogador esta perto.
    SetBlipAsShortRange(blip, Config.BlipShortRange ~= false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(p.label)
    EndTextCommandSetBlipName(blip)
    return blip
end

local function removeBlips(tbl)
    for _, entry in pairs(tbl) do
        if DoesBlipExist(entry.blip) then
            RemoveBlip(entry.blip)
        end
    end
    return {}
end

--- Repoe qualquer blip que o jogo tenha apagado (respawn, streaming, restart
--- de resource). Sem isso o ponto "desaparecia" e so voltava trocando de job.
local function ensureBlips(tbl)
    for key, entry in pairs(tbl) do
        if not entry.blip or not DoesBlipExist(entry.blip) then
            entry.blip = createBlip(entry.p)
        end
        tbl[key] = entry
    end
end

-- -------------------------------------------------------------------- blend
local function drawMarkerAt(p)
    local m = Config.MarkerPresets[p.tipo] or Config.MarkerPresets.servico
    local c = p.coords
    DrawMarker(
        m.type or Config.MarkerType or 0,
        c.x, c.y, c.z + (Config.MarkerZOffset or 0.0),
        0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        m.scale.x, m.scale.y, m.scale.z,
        m.color[1], m.color[2], m.color[3], m.color[4],
        false, false, 2, true, nil, nil, false
    )
end

local function drawText3D(x, y, z, text, alpha)
    local cor = Config.TextColor or { 255, 255, 255, 255 }
    SetDrawOrigin(x, y, z, 0)
    SetTextScale(0.0, Config.TextScale or 0.34)
    SetTextFont(Config.TextFont or 4)
    SetTextProportional(true)
    SetTextColour(cor[1], cor[2], cor[3], alpha or cor[4] or 255)
    SetTextOutline()
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

--- Alpha do texto: cheio ate 75% da distancia e fade linear no resto. Sem o
--- fade o nome "piscava" de um frame para o outro ao cruzar o limite.
local function textAlpha(dist)
    local limite = Config.DrawTextDistance
    local inicio = limite * 0.75
    if dist <= inicio then return 255 end
    local t = (dist - inicio) / (limite - inicio)
    if t >= 1.0 then return 0 end
    return math.floor(255 * (1.0 - t))
end

local function desenharLista(lista, coords)
    local desenhando = false
    for i = 1, #lista do
        local p = lista[i]
        local dist = #(coords - p.coords)
        if dist < Config.ShowMarkerDistance then
            desenhando = true
            -- semMarker: o resource dono ja desenha o marker no mesmo ponto
            -- (qbx_garages). Desenhar o nosso deixa dois cones sobrepostos.
            if not p.semMarker then
                drawMarkerAt(p)
            end
            if dist < Config.DrawTextDistance then
                drawText3D(p.coords.x, p.coords.y, p.coords.z + Config.TextHeight, p.label, textAlpha(dist))
            end
        end
    end
    return desenhando
end

-- ---------------------------------------------------------------- pontos/job
--- (Re)constroi os pontos e blips do job atual. Idempotente: pode ser
--- chamado a cada 15 s sem efeito colateral.
local function refreshJob()
    local data = QBX and QBX.PlayerData
    local name = data and data.job and data.job.name or nil
    if name == jobName then return end

    jobName = name
    jobPoints = {}
    blipsJob = removeBlips(blipsJob)

    local cfg = name and Config.Jobs[name]
    if not cfg or not cfg.enabled then
        if Config.Debug and name then
            print(('[srv1_jobblips] job "%s" sem pontos configurados'):format(name))
        end
        return
    end

    jobPoints = normalize(cfg.locations or {}, cfg)
    -- showMarkers = false no job: so blip + texto, sem cone (o resource do
    -- job ja desenha o ponto de interacao).
    if cfg.showMarkers == false then
        for _, p in ipairs(jobPoints) do
            p.semMarker = true
        end
    end

    if cfg.showBlips then
        for _, p in ipairs(jobPoints) do
            if not p.semBlip then
                blipsJob[keyOf(p)] = { p = p, blip = createBlip(p) }
            end
        end
    end

    if Config.Debug then
        local total = 0
        for _ in pairs(blipsJob) do total = total + 1 end
        print(('[srv1_jobblips] job "%s": %d ponto(s), %d blip(s)'):format(name, #jobPoints, total))
    end
end

-- Pontos publicos: criados uma vez, visiveis para todo mundo.
do
    local pontos = normalize(Config.Pontos or {}, { label = 'Ponto' })
    for _, p in ipairs(pontos) do
        publicPoints[#publicPoints + 1] = p
        if not p.semBlip then
            blipsPublicos[keyOf(p)] = { p = p, blip = createBlip(p) }
        end
    end
    if Config.Debug then
        local total = 0
        for _ in pairs(blipsPublicos) do total = total + 1 end
        print(('[srv1_jobblips] %d ponto(s) publico(s), %d blip(s) proprio(s)'):format(#publicPoints, total))
    end
end

-- ------------------------------------------------------------------ render
-- cache.ped e nil ate o jogador spawnar (o ox_lib so preenche quando o ped
-- existe). Sem essa guarda, GetEntityCoords(nil) estourava no start do
-- resource e matava o thread para sempre: nenhum marker era desenhado.
CreateThread(function()
    while true do
        local ped = cache.ped
        if not ped or ped == 0 then
            Wait(500)
        else
            local coords = GetEntityCoords(ped)
            local desenhando = desenharLista(publicPoints, coords)
            if desenharLista(jobPoints, coords) then desenhando = true end

            -- So gasta frame quando ha algum ponto perto; longe, dorme 300 ms.
            Wait(desenhando and 0 or 300)
        end
    end
end)

-- ------------------------------------------------------------- ciclo de vida
CreateThread(function()
    while not (QBX and QBX.PlayerData) do Wait(500) end
    refreshJob()
end)

-- Auto-cura dos blips e do job (cobre evento perdido e mudanca via server).
CreateThread(function()
    while true do
        Wait(Config.BlipCheckInterval or 15000)
        ensureBlips(blipsPublicos)
        ensureBlips(blipsJob)
        refreshJob()
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    refreshJob()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function()
    refreshJob()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    removeBlips(blipsPublicos)
    removeBlips(blipsJob)
end)
