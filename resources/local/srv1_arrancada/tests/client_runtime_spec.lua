-- tests/client_runtime_spec.lua — exercita o client sem FiveM.
-- Stubs de natives/lib, captura de handlers e NUI callbacks.
-- Rodar: lua tests/client_runtime_spec.lua

-- ---------------------------------------------------------------- stubs base
local threads = {}
CreateThread = function(fn) threads[#threads + 1] = fn end
SetTimeout = function() end
Wait = function() end

local function runThreads()
    local batch = threads
    threads = {}
    for _, fn in ipairs(batch) do fn() end
end

local handlers = {}
RegisterNetEvent = function(name, fn) handlers[name] = fn end
AddEventHandler = function() end
RegisterCommand = function() end

local function emit(name, ...)
    local fn = handlers[name]
    if fn then fn(...) end
end

TriggerEvent = function(name, ...) emit(name, ...) end

local nuiCallbacks = {}
RegisterNUICallback = function(name, fn) nuiCallbacks[name] = fn end

local nuiMessages = {}
SendNUIMessage = function(msg) nuiMessages[#nuiMessages + 1] = msg end
SetNuiFocus = function() end

vec3 = function(x, y, z) return { x = x, y = y, z = z } end
PlayerPedId = function() return 1 end
GetEntityCoords = function() return vec3(0.0, 0.0, 0.0) end
GetVehiclePedIsIn = function() return 0 end
GetEntityModel = function() return 0 end
GetLabelText = function() return 'Sultan' end
GetDisplayNameFromVehicleModel = function() return 'sultan' end
GetGameTimer = function() return 0 end
SetEntityCoords = function() end
SetEntityHeading = function() end
IsModelValid = function() return true end
RequestModel = function() end
HasModelLoaded = function() return true end
SetModelAsNoLongerNeeded = function() end
Wait = function() end

exports = {
    srv1_arrancada_maps = {
        getPoint = function() return { x = 10.0, y = 20.0, z = 30.0 } end,
        getRotation = function() return 90.0 end,
    },
}

ox_target = {
    addLocalEntity = function() end,
    removeLocalEntity = function() end,
}

-- ---------------------------------------------------------------- estado mock
local mockState = {
    id = 1, track = 'lsia', mode = 'duel', class = 'livre', status = 'entries_open',
    entries = 2, mine = nil, runs = {}, isStaff = true,
}

local mockBet = {
    runId = 1, a = 'A', b = 'B', closed = false,
    min = 100, max = 10000, pool = { a = 500, b = 300, count = 2 }, mine = nil,
}

local lastContext = nil

lib = {
    notify = function() end,
    callback = {
        await = function(name)
            if name == 'srv1_arrancada:state' then return mockState end
            if name == 'srv1_arrancada:betState' then return mockBet end
            if name == 'srv1_arrancada:placeBet' then return { ok = true, msg = 'ok' } end
            if name == 'srv1_arrancada:claim' then return { ok = true, msg = 'ok', total = 100 } end
            if name == 'srv1_arrancada:ranking' then return {} end
            if name == 'srv1_arrancada:records' then return {} end
            if name == 'srv1_arrancada:panel' then return { ok = true } end
            if name == 'srv1_arrancada:panelAction' then return { ok = true, msg = 'ok' } end
            if name == 'srv1_arrancada:analysis' then
                return { ok = true, run = { id = 3 }, traces = {}, track = { distance = 402.34 }, runs = {} }
            end
            return nil
        end,
    },
    registerContext = function(ctx) lastContext = ctx end,
    showContext = function() end,
    alertDialog = function() end,
    inputDialog = function() return { 500 } end,
    showTextUI = function() end,
    hideTextUI = function() end,
}

-- ---------------------------------------------------------------- carga
dofile('config.lua')
dofile('client/main.lua')
dofile('client/panel.lua')
dofile('client/npc.lua')
dofile('client/control.lua')

threads = {} -- descarta threads de topo (loops de NPC/posto)

-- ---------------------------------------------------------------- menu
emit('srv1_arrancada:menu')
runThreads()

assert(lastContext, 'menu nao registrou contexto')
assert(lastContext.id == 'srv1_arrancada_menu', 'id do contexto errado')
assert(#lastContext.options >= 3, 'menu com poucas opcoes')

-- ---------------------------------------------------------------- arvore
emit('srv1_arrancada:tree', 1200)
assert(nuiMessages[#nuiMessages].type == 'tree', 'tree nao enviou NUI')
assert(nuiMessages[#nuiMessages].delay == 1200, 'delay da arvore errado')

emit('srv1_arrancada:treeAbort')
assert(nuiMessages[#nuiMessages].type == 'treeAbort', 'abort nao enviou NUI')

-- ---------------------------------------------------------------- teleporte
emit('srv1_arrancada:tp', 'lsia', -6.0, 5.0)

-- ---------------------------------------------------------------- NUI callbacks
local result = nil
nuiCallbacks.load({}, function(r) result = r end)
assert(result and result.ok == true, 'nui load falhou')

result = nil
nuiCallbacks.action({ name = 'open', args = {} }, function(r) result = r end)
assert(result and result.ok == true, 'nui action falhou')

result = nil
nuiCallbacks.analysis({ runId = 3 }, function(r) result = r end)
assert(result and result.ok == true, 'nui analysis falhou')

result = nil
nuiCallbacks.close({}, function(r) result = r end)
assert(result and result.ok == true, 'nui close falhou')

print('OK — menu, arvore, teleporte e callbacks NUI')
