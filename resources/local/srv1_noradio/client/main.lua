-- =============================================================================
-- srv1_noradio — bloqueia o radio de MUSICA do veiculo.
--
-- O GTA religa o radio ao entrar no carro e aceita troca de estacao pela roda
-- de radio, entao nao basta desligar uma vez:
--   - SetFrontendRadioActive(false)  fecha a roda/frontend do radio;
--   - SetVehicleRadioEnabled(veh,false) + SetVehRadioStation(veh,'OFF')
--     desligam o audio e sao reaplicados enquanto o jogador esta no veiculo;
--   - controles 81/82/85 (proxima/anterior/roda) ficam desabilitados.
--
-- Nao toca no pma-voice: radio de VOZ (frequencia) continua funcionando.
-- =============================================================================

local RADIO_CONTROLS = {
    81, -- INPUT_VEH_NEXT_RADIO
    82, -- INPUT_VEH_PREV_RADIO
    85, -- INPUT_VEH_RADIO_WHEEL
}

CreateThread(function()
    SetFrontendRadioActive(false)

    while true do
        local veh = cache.vehicle

        if veh then
            SetVehicleRadioEnabled(veh, false)

            if GetVehRadioStation(veh) ~= 'OFF' then
                SetVehRadioStation(veh, 'OFF')
            end

            for i = 1, #RADIO_CONTROLS do
                DisableControlAction(0, RADIO_CONTROLS[i], true)
            end

            Wait(0)
        else
            Wait(500)
        end
    end
end)
