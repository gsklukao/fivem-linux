-- server/vehicle_info.lua — nome e placa do veiculo com API de servidor.
--
-- GetDisplayNameFromVehicleModel so existe no client, e o resource
-- qbx_vehicles nao esta instalado (so o qbx_core). Aqui usamos o catalogo do
-- qbx_core (GetVehiclesByHash) e o native de placa que o servidor expoe.

VehicleInfo = {}

---Nome de exibicao do modelo. Cai para o proprio modelo se nao achar.
function VehicleInfo.name(veh)
    local ok, model = pcall(GetEntityModel, veh)
    if not ok or not model then return 'veiculo' end

    local okHash, data = pcall(function() return exports.qbx_core:GetVehiclesByHash(model) end)
    if okHash and type(data) == 'table' and data.name and data.model then
        return tostring(data.name)
    end

    return 'veiculo'
end

---Placa sem espacos. String vazia quando o native nao responde.
function VehicleInfo.plate(veh)
    local ok, plate = pcall(GetVehicleNumberPlateText, veh)
    if not ok or type(plate) ~= 'string' then return '' end
    return (plate:gsub('^%s+', ''):gsub('%s+$', ''))
end
