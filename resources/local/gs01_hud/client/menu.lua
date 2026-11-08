-- Menu do HUD (keybind I) + preferencias do jogador.
-- As escolhas ficam em KVP do cliente, por isso valem para os
-- personagens daquele PC e nao sujam o banco.

HUD = HUD or {}

HUD.menu = {}

local KVP_KEY = 'srv1_hud:settings'

local defaults = {
    status = Config.Status.enabled,
    vehicle = Config.Vehicle.enabled,
    voice = Config.Voice.enabled,
    compass = Config.Compass.enabled,
    unit = Config.Vehicle.unit,
    accent = Config.Theme.accent,
    minimap = Config.Minimap.shape,
}

local settings = {}
local menuOpen = false

local function copyDefaults()
    local copy = {}
    for key, value in pairs(defaults) do copy[key] = value end
    return copy
end

local function sanitize(raw)
    local clean = copyDefaults()
    if type(raw) ~= 'table' then return clean end

    for _, key in ipairs({ 'status', 'vehicle', 'voice', 'compass' }) do
        if type(raw[key]) == 'boolean' then clean[key] = raw[key] end
    end
    if raw.unit == 'kmh' or raw.unit == 'mph' then clean.unit = raw.unit end
    if raw.minimap == 'square' or raw.minimap == 'circle' then clean.minimap = raw.minimap end
    if type(raw.accent) == 'string' and raw.accent:match('^#%x%x%x%x%x%x$') then
        clean.accent = raw.accent
    end
    return clean
end

local function load()
    local stored = GetResourceKvpString(KVP_KEY)
    if not stored then return copyDefaults() end

    local ok, decoded = pcall(json.decode, stored)
    if not ok or type(decoded) ~= 'table' then return copyDefaults() end
    return sanitize(decoded)
end

local function save()
    SetResourceKvp(KVP_KEY, json.encode(settings))
end

local function apply()
    Config.Status.enabled = settings.status
    Config.Vehicle.enabled = settings.vehicle
    Config.Voice.enabled = settings.voice
    Config.Compass.enabled = settings.compass
    Config.Vehicle.unit = settings.unit
    Config.Theme.accent = settings.accent

    if HUD.minimap then HUD.minimap.apply(settings.minimap) end

    HUD.menu.push()
end

function HUD.menu.settings()
    return settings
end

function HUD.menu.push()
    SendNUIMessage({
        action = 'settings',
        settings = settings,
        presets = Config.Theme.presets,
        lowThreshold = Config.Status.lowThreshold,
        maxSpeed = Config.Vehicle.maxSpeed,
    })
end

function HUD.menu.open()
    if menuOpen then return end

    -- servidor-de-teste: interacao unica. Celular (keepInput true) e inventario publicam
    -- estado; abrir o menu do HUD por cima rouba o foco da NUI deles.
    local phone = false
    pcall(function() phone = exports.npwd:isPhoneVisible() end)
    if phone or LocalPlayer.state.invOpen then return end

    menuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'menu', open = true, settings = settings })
end

function HUD.menu.close()
    if not menuOpen then return end
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'menu', open = false })
end

function HUD.menu.toggle()
    if menuOpen then HUD.menu.close() else HUD.menu.open() end
end

RegisterNUICallback('closeMenu', function(_, cb)
    HUD.menu.close()
    cb({ ok = true })
end)

-- A tela de morte fecha o menu por export (nao passa pelo HTML).
exports('closeMenu', function()
    HUD.menu.close()
end)

-- A NUI pede o estado ao carregar: se a primeira mensagem chegou antes
-- da pagina existir, isso recupera tema/acento/blocos sem reiniciar.
RegisterNUICallback('ready', function(_, cb)
    cb({
        settings = settings,
        presets = Config.Theme.presets,
        lowThreshold = Config.Status.lowThreshold,
        maxSpeed = Config.Vehicle.maxSpeed,
    })
end)

RegisterNUICallback('saveSettings', function(data, cb)
    settings = sanitize(data and data.settings)
    save()
    apply()
    cb({ ok = true })
end)

RegisterNUICallback('resetSettings', function(_, cb)
    settings = copyDefaults()
    save()
    apply()
    cb({ ok = true, settings = settings })
end)

settings = load()

CreateThread(function()
    Wait(500)
    apply()
end)

lib.addKeybind({
    name = 'srv1_hud_menu',
    description = 'Menu do HUD',
    defaultKey = Config.Menu.key,
    onPressed = HUD.menu.toggle,
})

RegisterCommand(Config.Menu.command, function()
    HUD.menu.toggle()
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
end)
