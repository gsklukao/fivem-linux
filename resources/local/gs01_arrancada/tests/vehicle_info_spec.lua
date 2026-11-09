-- tests/vehicle_info_spec.lua — nome/placa sem native de client.
-- Roda offline: lua5.4 tests/vehicle_info_spec.lua
--
-- Regressao: server/quickrace.lua chamava GetDisplayNameFromVehicleModel
-- (native de client) e o server estourava "attempt to call a nil value".

local model = 1234

GetEntityModel = function() return model end
GetVehicleNumberPlateText = function() return '  ABC 1234 ' end

local catalogo = { name = 'Dominator', model = 'dominator', hash = model }
exports = {
    qbx_core = {
        GetVehiclesByHash = function(_, hash)
            if hash == catalogo.hash then return catalogo end
            return {}
        end,
    },
}

assert(loadfile('server/vehicle_info.lua'))()

assert(VehicleInfo.name(1) == 'Dominator', 'nome do catalogo do qbx_core')
assert(VehicleInfo.plate(1) == 'ABC 1234', 'placa sem espacos')

-- Modelo fora do catalogo: cai para 'veiculo'.
model = 9999
assert(VehicleInfo.name(1) == 'veiculo', 'modelo desconhecido')

-- Native de placa ausente: string vazia, sem erro.
GetVehicleNumberPlateText = nil
assert(VehicleInfo.plate(1) == '', 'native ausente nao quebra')

-- GetEntityModel ausente: sem erro.
GetEntityModel = nil
assert(VehicleInfo.name(1) == 'veiculo', 'GetEntityModel ausente nao quebra')

print('OK — nome e placa do veiculo no servidor')
