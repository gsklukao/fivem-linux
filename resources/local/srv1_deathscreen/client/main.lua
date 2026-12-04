-- ============================================================
--  srv1_deathscreen — client
--
--  Fonte da verdade da morte: statebag 'qbx_medical:deathState'
--  (1 = vivo, 2 = parada, 3 = morto). A tela abre/fecha por ele;
--  o qbx_medical continua dono do revive, do respawn e do IML.
--
--  Enquanto aberta: NUI com foco (teclado/mouse vao para o HTML),
--  controles desligados, npwd e ox_target bloqueados, pma-voice sem
--  falar/ouvir. O unico caminho de saida do jogador e o E (segurar),
--  tratado no HTML e repassado por NUI callback.
-- ============================================================

local STATE_BAG = 'qbx_medical:deathState'
local ALIVE, LAST_STAND, DEAD = 1, 2, 3

local uiOpen = false
local mode -- 'laststand' | 'dead'
local muted = {} -- serverId -> 'death' (mutado por nos) | 'pre' (ja estava mutado)
local prevDisableProximity
local weapons = {}
local lastKiller, lastWeapon
local emsReadyAt = 0

local function ped() return PlayerPedId() end

-- pcall sem barulho: resource opcional ausente nao pode derrubar a morte.
local function safe(fn, ...)
    local ok, ret = pcall(fn, ...)
    if ok then return ret end
    return nil
end

local function serverId() return GetPlayerServerId(PlayerId()) end
local function started(name) return GetResourceState(name) == 'started' end

-- ------------------------------------------------------------ voz

local function muteAround()
    if not Config.block.voice or not started('pma-voice') then return end

    local players = GetActivePlayers()
    local me = serverId()
    for i = 1, #players do
        local sid = GetPlayerServerId(players[i])
        if sid ~= me and not muted[sid] then
            local ok, already = pcall(function() return exports['pma-voice']:isPlayerMuted(sid) end)
            if ok and already then
                -- Respeita o mute que o jogador ja tinha feito.
                muted[sid] = 'pre'
            else
                local mutedOk = pcall(function() exports['pma-voice']:toggleMutePlayer(sid) end)
                if mutedOk then muted[sid] = 'death' end
            end
        end
    end
end

local function unmuteAround()
    for sid, origem in pairs(muted) do
        if origem == 'death' then
            safe(function()
                if exports['pma-voice']:isPlayerMuted(sid) then
                    exports['pma-voice']:toggleMutePlayer(sid)
                end
            end)
        end
    end
    muted = {}
end

-- -------------------------------------------------------- bloqueios

local function blockAll()
    if Config.block.phone and started('npwd') then
        -- setPhoneVisible antes de desabilitar: com o telefone ja desabilitado
        -- o proprio npwd recusa fechar.
        safe(function() exports.npwd:setPhoneVisible(false) end)
        safe(function() exports.npwd:setPhoneDisabled(true) end)
        safe(function()
            if exports.npwd:isInCall() then exports.npwd:endCall() end
        end)
    end

    if Config.block.target then
        safe(function() exports.ox_target:disableTargeting(true) end)
    end

    if Config.block.inventory then
        safe(function() exports.ox_inventory:closeInventory() end)
    end

    -- Fecha o que estiver aberto por cima da cena. O lib.<x> aqui cai nos
    -- exports do ox_lib (interface client), entao fecha a NUI dele mesmo.
    if Config.block.hud then
        safe(function() exports.srv1_hud:closeMenu() end)
    end
    safe(function() lib.hideContext() end)
    safe(function() lib.hideMenu() end)
    safe(function() lib.closeAlertDialog() end)
    safe(function() lib.closeInputDialog() end)
    safe(function() lib.hideRadial() end)
    if started('qbx_radialmenu') then
        TriggerEvent('radialmenu:client:deadradial', true)
    end

    if Config.block.voice and started('pma-voice') then
        prevDisableProximity = LocalPlayer.state.disableProximity
        -- pma-voice para de montar a lista de alvos de voz -> microfone mudo
        -- sem mexer em NetworkSetVoiceActive (o README do pma-voice proibe).
        LocalPlayer.state:set('disableProximity', true, false)
        safe(function() exports['pma-voice']:setVoiceProperty('radioEnabled', false) end)
        muteAround()
    end
end

local function unblockAll()
    if Config.block.phone and started('npwd') then
        safe(function() exports.npwd:setPhoneDisabled(false) end)
    end

    if Config.block.target then
        safe(function() exports.ox_target:disableTargeting(false) end)
    end

    if Config.block.voice and started('pma-voice') then
        LocalPlayer.state:set('disableProximity', prevDisableProximity == true, false)
        safe(function() exports['pma-voice']:setVoiceProperty('radioEnabled', true) end)
        unmuteAround()
    end
end

-- ------------------------------------------------------------- NUI

local function sendOpen()
    local total = mode == 'dead' and Config.deathSeconds or Config.lastStandSeconds
    local hold = mode == 'dead' and Config.skipHoldMs or Config.giveUpHoldMs

    SendNUIMessage({
        action = 'open',
        data = {
            mode = mode,
            total = total,
            remaining = total,
            hold = hold,
            killer = lastKiller,
            weapon = lastWeapon,
            ems = Config.ems.enabled,
            emsCooldown = Config.ems.cooldownMs,
        },
    })
end

local function startControlLock()
    CreateThread(function()
        while uiOpen do
            DisableAllControlActions(0)
            -- E liberado como rede de seguranca: se o foco da NUI cair (ESC),
            -- o proprio qbx_medical ainda captura o "segurar E" dele.
            EnableControlAction(0, 38, true)
            Wait(0)
        end
    end)
end

local function startGuard()
    CreateThread(function()
        while uiOpen do
            if not uiOpen then break end
            SetNuiFocus(true, true)
            SetNuiFocusKeepInput(false)
            if Config.block.target then
                safe(function() exports.ox_target:disableTargeting(true) end)
            end
            muteAround()
            -- O qbx_medical reexibe o "segure E" do laststand; a cena ja diz.
            safe(function() lib.hideTextUI() end)
            Wait(Config.guardMs)
        end
    end)
end

local function openUI(newState)
    local newMode = newState == DEAD and 'dead' or 'laststand'

    if not uiOpen then
        uiOpen = true
        mode = newMode
        blockAll()
        -- o qbx_medical deixa um textUI "segure E" no canto; a tela ja diz isso.
        if lib and lib.hideTextUI then pcall(lib.hideTextUI) end
        startControlLock()
        startGuard()
        sendOpen()
        return
    end

    if mode ~= newMode then
        mode = newMode
        sendOpen()
    end
end

local function closeUI()
    if not uiOpen then
        mode = nil
        return
    end

    uiOpen = false
    mode = nil
    SendNUIMessage({ action = 'close' })
    SetNuiFocus(false, false)
    -- a thread de guarda pode ter acabado de reaplicar o foco no mesmo frame.
    SetTimeout(150, function()
        if not uiOpen then SetNuiFocus(false, false) end
    end)
    unblockAll()
    lastKiller, lastWeapon = nil, nil
    emsReadyAt = 0
end

-- ------------------------------------------------------- statebag

local function onDeathState(value)
    if value == DEAD or value == LAST_STAND then
        openUI(value)
    elseif value == ALIVE then
        closeUI()
    end
end

AddStateBagChangeHandler(STATE_BAG, ('player:%d'):format(serverId()), function(_, _, value)
    onDeathState(tonumber(value))
end)

-- Entrou no servidor / resource reiniciou no meio da morte.
CreateThread(function()
    while not LocalPlayer.state.isLoggedIn do Wait(500) end
    Wait(1500)
    onDeathState(tonumber(LocalPlayer.state[STATE_BAG]))

    while true do
        Wait(2000)
        pcall(function() weapons = exports.qbx_core:GetWeapons() end)
        if weapons and next(weapons) then break end
    end
end)

AddEventHandler('QBCore:Client:OnPlayerUnload', closeUI)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    SendNUIMessage({ action = 'close' })
    SetNuiFocus(false, false)
    unblockAll()
end)

-- -------------------------------------------------------- matador

AddEventHandler('gameEventTriggered', function(name, data)
    if name ~= 'CEventNetworkEntityDamage' then return end
    if data[1] ~= ped() then return end

    local attacker, weapon = data[2], data[7]
    local playerIndex = attacker and attacker ~= 0 and NetworkGetPlayerIndexFromPed(attacker) or -1
    lastKiller = playerIndex ~= -1 and GetPlayerName(playerIndex) or nil

    local item = weapons and weapons[weapon]
    lastWeapon = item and item.label or nil
end)

-- ---------------------------------------------------- NUI callbacks

RegisterNUICallback('loaded', function(_, cb)
    if uiOpen then sendOpen() end
    cb({ ok = true })
end)

RegisterNUICallback('giveUp', function(_, cb)
    if mode == 'laststand' then
        local ok = pcall(function() exports.qbx_medical:GiveUpLastStand() end)
        if not ok then
            -- patch f4o ausente: cai pela morte normal do qbx_medical.
            safe(function() exports.qbx_medical:KillPlayer() end)
        end
    end
    cb({ ok = true })
end)

RegisterNUICallback('skipDeath', function(_, cb)
    if mode == 'dead' then
        TriggerEvent('qbx_medical:client:skipDeath')
    end
    cb({ ok = true })
end)

RegisterNUICallback('callEms', function(_, cb)
    if not Config.ems.enabled or mode ~= 'laststand' then
        cb({ ok = false })
        return
    end

    local now = GetGameTimer()
    if now < emsReadyAt then
        cb({ ok = false, wait = emsReadyAt - now })
        return
    end

    emsReadyAt = now + Config.ems.cooldownMs
    TriggerServerEvent(Config.ems.event)
    cb({ ok = true, wait = Config.ems.cooldownMs })
end)
