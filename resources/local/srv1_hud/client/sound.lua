-- ============================================================================
--  srv1_hud — sons de interface
--
--  Um unico caminho: HUD.sound(nome) -> SendNUIMessage -> html/audio.js toca
--  html/audio/<nome>.ogg. Nada de som por frame: isso e event-driven.
--
--  Quem usa:
--    * srv1_seatbelt  -> TriggerEvent('srv1_hud:sound', 'buckle_on'|'buckle_off')
--    * este arquivo    -> zipper_open/zipper_close ao ver invOpen mudar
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
-- O ox_inventory publica LocalPlayer.state.invOpen (local statebag) em toda
-- abertura: inventario do jogador, stash/porta-malas e drop. Nao precisa de
-- patch no resource: so observar a transicao.
CreateThread(function()
    local last = LocalPlayer.state.invOpen and true or false

    while true do
        Wait(120)

        local open = LocalPlayer.state.invOpen and true or false
        if open ~= last then
            if Config.Sound.enabled and Config.Sound.zipper then
                HUD.sound(open and 'zipper_open' or 'zipper_close')
            end
            last = open
        end
    end
end)
