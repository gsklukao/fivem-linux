-- Status vitais: vida, colete, fome e sede.
-- Fome/sede vem dos statebags do qbx_core (server/loops.lua), entao
-- o HUD so le — quem decide o metabolismo e o core.

HUD = HUD or {}

HUD.status = {}

local function clamp(value, min, max)
    if value < min then return min end
    if value > max then return max end
    return value
end

---@return number
local function readHunger()
    local hunger = LocalPlayer.state.hunger
    if type(hunger) ~= 'number' then
        hunger = QBX.PlayerData and QBX.PlayerData.metadata and QBX.PlayerData.metadata.hunger
    end
    return clamp(tonumber(hunger) or 100, 0, 100)
end

---@return number
local function readThirst()
    local thirst = LocalPlayer.state.thirst
    if type(thirst) ~= 'number' then
        thirst = QBX.PlayerData and QBX.PlayerData.metadata and QBX.PlayerData.metadata.thirst
    end
    return clamp(tonumber(thirst) or 100, 0, 100)
end

function HUD.status.read()
    local ped = cache.ped

    return {
        health = clamp(GetEntityHealth(ped) - 100, 0, 100),
        armor = clamp(GetPedArmour(ped), 0, 100),
        hunger = readHunger(),
        thirst = readThirst(),
    }
end
