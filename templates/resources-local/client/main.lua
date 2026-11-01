-- Cliente do <nome_do_resource>.
--
-- ADR-001 / docs/_lab/regra-cliente-servidor.md: o cliente SO DESENHA e PEDE.
-- Nada de decidir permissao, dinheiro ou item aqui — quem decide e o servidor.

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if Config.Debug then print('^2[<nome_do_resource>]^7 cliente iniciado') end
end)
