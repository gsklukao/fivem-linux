-- ============================================================
--  srv1_deathscreen — configuracao
--
--  A REGRA da morte continua no qbx_medical. Aqui so a tela e o
--  bloqueio. Os tempos abaixo precisam espelhar:
--    qbx_medical/config/client.lua
--      laststandReviveInterval = 360   (parada cardiaca)
--      deathTime               = 10    (IML -> cemiterio)
-- ============================================================

Config = {}

-- Tempo desenhado no relogio da NUI (o qbx_medical e quem manda).
Config.lastStandSeconds = 360
Config.deathSeconds = 10

-- Segurar E na parada = desistir (mesmo 5 s do qbx_medical).
Config.giveUpHoldMs = 5000
-- Segurar E na morte definitiva = adiantar o IML.
Config.skipHoldMs = 1200

-- Botao "pedir socorro" (reforca o alerta que o qbx_medical ja manda).
Config.ems = {
    enabled = true,
    cooldownMs = 45000,
    event = 'hospital:server:ambulanceAlert',
}

-- O que fica bloqueado enquanto a tela esta aberta.
Config.block = {
    phone = true,      -- npwd: fecha e desabilita
    voice = true,      -- pma-voice: sem falar (disableProximity) e sem ouvir (mute)
    target = true,     -- ox_target
    inventory = true,  -- ox_inventory: fecha a mochila
    hud = true,        -- srv1_hud: fecha o menu de ajustes
}

-- Reaplicar foco/bloqueios a cada N ms (mata ESC e reabertura de NUI).
Config.guardMs = 500
