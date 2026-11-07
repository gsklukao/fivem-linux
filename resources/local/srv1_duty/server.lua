-- srv1_duty — "sair do servico automatico" ao desconectar.
--
-- Problema: o qbx_core persiste job.onduty no banco (players.job). Quem caia
-- ou deslogava em servico voltava em servico na proxima sessao.
--
-- Aqui:
--   * ao dropar, forca onduty = false ANTES do Save do qbx_core (o evento
--     QBCore:Server:PlayerDropped e disparado dentro do handler playerDropped,
--     antes de player.Functions.Save());
--   * ao carregar, se o personagem ainda vier marcado como on-duty, corrige.

local function forceOffDuty(player)
    if not player or not player.PlayerData then return end

    local job = player.PlayerData.job
    if job and job.onduty then
        player.Functions.SetJobDuty(false)
    end
end

AddEventHandler('QBCore:Server:PlayerDropped', forceOffDuty)
AddEventHandler('QBCore:Server:PlayerLoaded', forceOffDuty)
