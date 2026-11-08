-- ============================================================================
--  srv1_hud — sons de interface
--
--  Um unico caminho: HUD.sound(nome) -> SendNUIMessage -> html/audio.js toca
--  html/audio/<nome>.ogg. Nada de som por frame: isso e event-driven.
--
--  Quem usa:
--    * srv1_seatbelt  -> TriggerEvent('srv1_hud:sound', 'buckle_on'|'buckle_off')
--    * este arquivo    -> familia_open/close ao ver invOpen mudar
-- ============================================================================

HUD = HUD or {}

---@param name string
function HUD.sound(name)
    if not Config.Sound.enabled then return end
    if type(name) ~= 'string' or name == '' then return end

    SendNUIMessage({
        action = 'sound',
        name = name,
        volume = Config.Sound.volume,
    })
end

AddEventHandler('srv1_hud:sound', function(name)
    HUD.sound(name)
end)

-- ---------------------------------------------------------------- mochila
-- O ox_inventory publica LocalPlayer.state.invOpen + invType (patch f4s) em
-- toda abertura: inventario do jogador, stash/bau, porta-malas, porta-luvas,
-- drop, loja e bancada. Aqui so observamos a transicao e escolhemos a familia.
local families = {
    player = 'zipper',
    drop = 'zipper',
    newdrop = 'zipper',

    stash = 'chest',
    container = 'chest',
    policeevidence = 'chest',

    trunk = 'trunk',
    dumpster = 'trunk',

    glovebox = 'glovebox',

    shop = 'click',
    crafting = 'click',
    inspect = 'click',
}

---@param kind string|nil
---@return string familia
local function familyFor(kind)
    if type(kind) ~= 'string' then return 'click' end
    return families[kind] or 'click'
end

CreateThread(function()
    local last = LocalPlayer.state.invOpen and true or false
    local family = 'zipper'

    while true do
        Wait(120)

        local open = LocalPlayer.state.invOpen and true or false

        if open ~= last then
            if open then
                family = familyFor(LocalPlayer.state.invType)
            end

            if Config.Sound[family] then
                HUD.sound(family .. (open and '_open' or '_close'))
            end

            last = open
        end
    end
end)
