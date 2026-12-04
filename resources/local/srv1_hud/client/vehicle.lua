-- Veiculo: velocidade, marcha, combustivel e saude do motor.
-- So devolve dado quando o ped esta dentro de um veiculo.

HUD = HUD or {}

HUD.vehicle = {}

local function clamp(value, min, max)
    if value < min then return min end
    if value > max then return max end
    return value
end

---@return table|nil
function HUD.vehicle.read()
    local veh = cache.vehicle
    if not veh or not DoesEntityExist(veh) then return nil end

    local rawSpeed = GetEntitySpeed(veh)
    local multiplier = Config.Vehicle.unit == 'mph' and 2.23694 or 3.6
    local gear = GetVehicleCurrentGear(veh)

    local gearLabel
    if rawSpeed < 0.5 then
        gearLabel = 'N'
    elseif gear == 0 then
        gearLabel = 'R'
    else
        gearLabel = tostring(gear)
    end

    return {
        speed = math.floor(rawSpeed * multiplier + 0.5),
        gear = gearLabel,
        fuel = math.floor(clamp(GetVehicleFuelLevel(veh), 0, 100)),
        engine = math.floor(clamp(GetVehicleEngineHealth(veh) / 10, 0, 100)),
        engineOn = GetIsVehicleEngineRunning(veh),
        belt = LocalPlayer.state.seatbelt == true,
    }
end
