-- Servidor do <nome_do_resource>.
--
-- Tudo que envolve jogador (job, item, dinheiro, distancia) e decidido AQUI.
-- O cliente nunca e fonte da verdade (ADR-001).

--- Exemplo de export usada por outro resource.
---@param src number
---@return boolean
local function exemplo(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false end
    return true
end

exports('Exemplo', exemplo)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if Config.Debug then print('^2[<nome_do_resource>]^7 servidor iniciado') end
end)
