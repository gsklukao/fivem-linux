-- Interior do Pillbox Hill Medical Center (variante rc12b).
--
-- No GTA V o hospital fica no estado "destruido" (rc12b_default/destroyed), e o
-- interior limpo precisa ser pedido explicitamente. Sem isso as camas, o duty e
-- o armario do qbx_ambulancejob (x ~ 298..360, y ~ -600..-583, z ~ 43) caem no
-- vazio: o respawn coloca o jogador numa cama que nao existe.
--
-- Lista baseada no pacote comunitario "PillboxHospital-by-Jobscraft" (mesmo
-- conjunto de IPLs), sem os .ydr de retextura — aqui usamos a geometria
-- original da Rockstar. Se um dia entrar um MLO retexturizado, este resource
-- pode sair.
CreateThread(function()
    RemoveIpl('rc12b_destroyed')
    RemoveIpl('rc12b_default')
    RemoveIpl('rc12b_fixed')
    RequestIpl('rc12b_hospitalinterior')
    RequestIpl('rc12b_hospitalinterior_lod')
end)
