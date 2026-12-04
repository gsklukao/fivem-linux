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

-- Arremesso pelo para-brisa. Acima de `minSpeed` o ped atravessa o vidro da
-- frente (SmashVehicleWindow index 6) e voa na direcao do movimento.
-- Abaixo disso, mantem o comportamento antigo (sai pela porta + ragdoll).
Config.crash.windshield = {
    enabled = true,
    minSpeed = 12.0,   -- m/s (~43 km/h) para atravessar o vidro
    force = 0.75,      -- fracao da velocidade do carro usada no arremesso
    maxForce = 28.0,   -- teto da velocidade aplicada (m/s)
    lift = 2.2,        -- componente vertical (m/s)
    damagePerMs = 1.8, -- dano = velocidade * isso
    minDamage = 8,
    maxDamage = 55,
    lethal = false,    -- true = alta velocidade pode matar
}

Config.notify = true
