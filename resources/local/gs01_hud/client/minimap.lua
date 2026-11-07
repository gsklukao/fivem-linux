-- Minimapa: forma (quadrado/redondo) e posicao.
-- Os .ytd ficam em stream/ (squaremap, circlemap) — mesma tecnica do
-- qbx_hud: troca a mascara do radar e reposiciona os componentes.

HUD = HUD or {}

HUD.minimap = {}

local currentShape

-- Em telas mais largas que 16:9 o radar precisa andar um pouco para
-- a esquerda, senao encosta na borda. Mesma conta do qbx_hud.
local function aspectOffset()
    local resX, resY = GetActiveScreenResolution()
    local defaultRatio = 1920 / 1080
    local ratio = resX / resY
    if ratio <= defaultRatio then return 0.0 end
    return ((defaultRatio - ratio) / 3.6) - 0.008
end

local function refreshRadar()
    CreateThread(function()
        SetBigmapActive(true, false)
        Wait(60)
        SetBigmapActive(false, false)
    end)
end

---@param shape 'square'|'circle'|nil
function HUD.minimap.apply(shape)
    shape = (shape == 'circle') and 'circle' or 'square'
    if shape == currentShape then return end
    currentShape = shape
    Config.Minimap.shape = shape

    local dict = shape == 'circle' and 'circlemap' or 'squaremap'
    lib.requestStreamedTextureDict(dict, 5000)

    AddReplaceTexture('platform:/textures/graphics', 'radarmasksm', dict, 'radarmasksm')
    AddReplaceTexture('platform:/textures/graphics', 'radarmask1g', dict, 'radarmasksm')

    local offset = aspectOffset() + (Config.Minimap.offsetX or 0.0)

    if shape == 'circle' then
        SetMinimapClipType(1)
        SetMinimapComponentPosition('minimap', 'L', 'B', -0.0100 + offset, -0.030, 0.180, 0.258)
        SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.200 + offset, 0.0, 0.065, 0.20)
        SetMinimapComponentPosition('minimap_blur', 'L', 'B', 0.0 + offset, 0.015, 0.252, 0.338)
    else
        SetMinimapClipType(0)
        SetMinimapComponentPosition('minimap', 'L', 'B', 0.0 + offset, -0.047, 0.1638, 0.183)
        SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.0 + offset, 0.0, 0.128, 0.20)
        SetMinimapComponentPosition('minimap_blur', 'L', 'B', -0.01 + offset, 0.025, 0.262, 0.300)
    end

    local north = GetNorthRadarBlip()
    if north ~= 0 then SetBlipAlpha(north, 0) end

    refreshRadar()
end

CreateThread(function()
    Wait(1000)
    DisplayRadar(true)
    HUD.minimap.apply(Config.Minimap.shape)
end)
