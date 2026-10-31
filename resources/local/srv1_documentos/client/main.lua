-- Client-side: sem escrita direta no banco. Apenas UI/visual se necessario no futuro.
-- Segue ADR-001: servidor e fonte da verdade.
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    if Config and Config.Debug then print('^2[srv1_documentos]^7 Client iniciado') end
end)
