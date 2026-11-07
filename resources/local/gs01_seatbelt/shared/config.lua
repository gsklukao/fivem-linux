-- ============================================================
--  srv1_seatbelt — configuracao
--
--  O cinto e so um statebag local (LocalPlayer.state.seatbelt).
--  O HUD le esse valor; ninguem depende de servidor.
-- ============================================================

Config = {}

-- Tecla/command para afivelar (so dentro do veiculo).
Config.key = 'B'
Config.command = 'cinto'

-- Ejecao em colisao. A checagem compara a velocidade a cada
-- `windowMs`: se o carro perdeu `drop` m/s de uma vez, e batida.
Config.crash = {
    enabled = true,
    windowMs = 100,
    minSpeed = 10.0, -- m/s (~36 km/h) antes da batida
    drop = 6.0,      -- m/s perdidos na janela
    minDamage = 5,
    maxDamage = 20,
}

Config.notify = true
