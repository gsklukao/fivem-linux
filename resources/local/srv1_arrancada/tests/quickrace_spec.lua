-- tests/quickrace_spec.lua — callbacks da corrida rapida com stubs do FiveM.
-- Roda offline: lua5.4 tests/quickrace_spec.lua
--
-- Regressao: GetDisplayNameFromVehicleModel (native de client) derrubava
-- quickSolo com "attempt to call a nil value" e o jogador so via "falhou".

function vec3(x, y, z)
    return setmetatable({ x = x, y = y, z = z }, {
        __sub = function(a, b) return vec3(a.x - b.x, a.y - b.y, a.z - b.z) end,
        __len = function(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end,
    })
end

GetGameTimer = function() return 0 end
GetPlayerPed = function() return 1 end
GetEntityCoords = function() return vec3(0.0, 0.0, 0.0) end
GetVehiclePedIsIn = function() return 2 end
GetPedInVehicleSeat = function() return 1 end
GetEntityModel = function() return 1234 end
GetVehicleNumberPlateText = function() return ' ABC 1234 ' end
GetPlayerName = function() return 'Fulano' end
GetHashKey = function(name) return name == 'dominator' and 1234 or 99 end
TriggerClientEvent = function() end
AddEventHandler = function() end

exports = {
    qbx_core = {
        GetPlayer = function()
            return { PlayerData = { citizenid = 'abc123', charinfo = { firstname = 'Fu', lastname = 'Lano' } } }
        end,
        GetVehiclesByHash = function() return { name = 'Dominator', model = 'dominator' } end,
    },
}

Arrancada = {
    quick = { enabled = true, cooldown = 20, radius = 250.0, maxDuelDistance = 15.0, vehicles = 'any' },
}

Tracks = {
    dragclean = {
        id = 'dragclean', label = 'Drag Clean', shortLabel = 'dragclean',
        origin = { x = 0.0, y = 0.0, z = 0.0 }, bearing = 0.0, distance = 100.0,
        checkpoints = {}, lanes = { a = { d = 0.0, l = 0.0 }, b = { d = 0.0, l = -9.61 } },
    },
}

local handlers = {}
lib = { callback = { register = function(name, fn) handlers[name] = fn end } }

-- begin dispara onDone na hora: exercita saveRecord/notify sem esperar o loop.
Timing = {
    isActive = function() return false end,
    begin = function(opts)
        if opts.onDone then
            opts.onDone({
                a = { et = 9.5, rt = 0.2, trap = 210.0, foul = false, dnf = false },
                b = { et = 10.0, rt = 0.3, trap = 200.0, foul = false, dnf = false },
                winner = 'a',
            })
        end
        return true
    end,
}

local gravados = {}
DB = {
    addRecord = function(track, class, entry, et) gravados[#gravados + 1] = { track, class, entry.vehicle, entry.plate, et } end,
    records = function() return { { name = 'Fu Lano', et = 9.5, trap = 210.0 } } end,
}

assert(loadfile('server/vehicle_info.lua'))()
assert(loadfile('server/quickrace.lua'))()

-- treino solo
local res = handlers['srv1_arrancada:quickSolo'](1, 'dragclean')
assert(type(res) == 'table' and res.ok == true, 'quickSolo deveria iniciar: ' .. tostring(res and res.msg))

-- pista desconhecida
res = handlers['srv1_arrancada:quickSolo'](1, 'naoexiste')
assert(res.ok == false, 'pista desconhecida deveria recusar')

-- duelo: convite para o alvo (cooldown do treino nao vale para o desafio)
QuickRace.cooldown = {}
res = handlers['srv1_arrancada:quickDuel'](1, 2, 'dragclean')
assert(res.ok == true, 'quickDuel deveria convidar: ' .. tostring(res and res.msg))

res = handlers['srv1_arrancada:duelAnswer'](2, 1, true)
assert(res.ok == true, 'duelAnswer deveria aceitar: ' .. tostring(res and res.msg))

-- recordes
res = handlers['srv1_arrancada:quickRecords'](1, 'dragclean')
assert(type(res) == 'table' and res[1] and res[1].et == 9.5, 'quickRecords deveria devolver o top 5')

-- lista restrita: modelo fora da lista recusa antes do Timing
Arrancada.quick.vehicles = 'list'
Arrancada.quick.vehicleList = { 'sultan' }
Arrancada.quick.cooldown = 0
QuickRace.cooldown = {}
res = handlers['srv1_arrancada:quickSolo'](1, 'dragclean')
assert(res.ok == false and res.msg:find('nao permitido'), 'veiculo fora da lista deveria recusar')

-- modelo na lista: passa
Arrancada.quick.vehicleList = { 'dominator' }
res = handlers['srv1_arrancada:quickSolo'](1, 'dragclean')
assert(res.ok == true, 'veiculo da lista deveria correr: ' .. tostring(res and res.msg))

-- placa sem espacos chegou ao DB
assert(gravados[1] and gravados[1][4] == 'ABC 1234', 'placa normalizada')

print('OK — quickSolo, quickDuel, quickRecords e lista de carros')
