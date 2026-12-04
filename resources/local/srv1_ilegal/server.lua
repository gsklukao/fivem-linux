-- srv1_ilegal - servidor
--
-- O cliente so PEDE: quem decide se revela o ponto e se abre a loja e aqui.
-- Regra do projeto (regra-cliente-servidor.md / ADR-001): nada de confiar em
-- "abre o mercado" vindo do cliente.
--
-- O que este resource NAO faz: nao cria item, nao mexe em dinheiro, nao le
-- metadata. Quem cobra e entrega e o ox_inventory (forceOpenInventory).

local revelado = {}

local function notificar(src, tipo, msg)
    TriggerClientEvent('ox_lib:notify', src, { type = tipo, description = msg })
end

---@param src number
---@return table|nil job
local function jobDoJogador(src)
    local player = exports.qbx_core:GetPlayer(src)
    return player and player.PlayerData and player.PlayerData.job or nil
end

---@param job table|nil
---@return boolean bloqueado
local function bloqueado(job)
    if not job then return true end
    for _, tipo in ipairs(Config.TiposBloqueados or {}) do
        if job.type == tipo then return true end
    end
    for _, nome in ipairs(Config.JobsBloqueados or {}) do
        if job.name == nome then return true end
    end
    return false
end

-- ------------------------------------------------------------------ /ilegal
-- Registrado no servidor: o chat manda para ca e o cliente nao consegue
-- "revelar" sozinho.
RegisterCommand(Config.Comando, function(source)
    if source == 0 then return end -- console nao tem personagem

    local job = jobDoJogador(source)
    if not job then return end

    if bloqueado(job) then
        notificar(source, 'error', 'Voce nao tem contato com o Mercado Negro.')
        return
    end

    revelado[source] = not revelado[source]
    TriggerClientEvent('srv1_ilegal:cliente:revelar', source, revelado[source])
end, false)

-- ------------------------------------------------------------- abrir a loja
RegisterNetEvent('srv1_ilegal:server:abrir', function()
    local src = source
    if not revelado[src] then return end

    local job = jobDoJogador(src)
    if bloqueado(job) then
        notificar(src, 'error', 'Voce nao tem contato com o Mercado Negro.')
        return
    end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end

    local dist = #(GetEntityCoords(ped) - Config.MercadoNegro.coords)
    if dist > Config.MercadoNegro.interagirDistance + 1.0 then
        notificar(src, 'error', 'Chegue mais perto do ponto.')
        return
    end

    local aberto = exports.ox_inventory:forceOpenInventory(src, 'shop', {
        type = Config.MercadoNegro.loja,
        id = Config.MercadoNegro.id,
    })

    if not aberto then
        notificar(src, 'error', 'O Mercado Negro esta fechado agora.')
    end
end)

-- ------------------------------------------------------------------- limpeza
AddEventHandler('playerDropped', function()
    revelado[source] = nil
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    revelado = {}
end)
