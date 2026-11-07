-- Voz: nivel de proximidade do pma-voice + indicador de fala.
-- pma-voice publica LocalPlayer.state.proximity = { index, distance, mode }.

HUD = HUD or {}

HUD.voice = {}

function HUD.voice.read()
    local proximity = LocalPlayer.state.proximity
    local index = proximity and proximity.index or 1

    return {
        index = index,
        talking = MumbleIsPlayerTalking(PlayerId()) == 1,
        radio = (LocalPlayer.state.radioChannel or 0) ~= 0,
    }
end
