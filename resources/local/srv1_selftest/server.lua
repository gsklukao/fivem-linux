-- srv1_selftest — checagem de saude do servidor (gate das fases).
--
-- Roda sozinho a cada boot e imprime uma linha por item:
--   [SELFTEST] OK    recurso qbx_idcard
--   [SELFTEST] FALHA item id_card no ox_inventory
--   [SELFTEST] resumo: 14/14 (fase F4c)
--
-- Regra: so LE estado (recursos, exports, banco). Nao cria, nao altera, nao
-- da item para ninguem. O resultado e consumido por scripts/fase-check.sh.
--
-- Rodar de novo sem reiniciar (console do txAdmin): srv1_selftest

local checks = {}

---@param label string
---@param fn fun(): boolean, string?
local function add(label, fn)
    checks[#checks + 1] = { label = label, fn = fn }
end

local function started(name)
    return GetResourceState(name) == 'started'
end

local function hasExport(resource, name)
    local ok = pcall(function()
        local fn = exports[resource][name]
        assert(fn, ('export %s:%s nao existe'):format(resource, name))
    end)
    return ok
end

local function itemExists(name)
    local ok, item = pcall(function()
        return exports.ox_inventory:Items(name)
    end)
    return ok and item ~= nil
end

local function tableExists(name)
    local ok, count = pcall(function()
        return MySQL.scalar.await(
            'SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?',
            { name }
        )
    end)
    return ok and count == 1
end

-- ---------------------------------------------------------------- recursos
add('recurso oxmysql', function() return started('oxmysql') end)
add('recurso ox_lib', function() return started('ox_lib') end)
add('recurso ox_target', function() return started('ox_target') end)
add('recurso ox_inventory', function() return started('ox_inventory') end)
add('recurso qbx_core', function() return started('qbx_core') end)
add('recurso srv1_documentos', function() return started('srv1_documentos') end)
add('recurso qbx_vehicles', function() return started('qbx_vehicles') end)
add('recurso illenium-appearance', function() return started('illenium-appearance') end)
add('recurso MugShotBase64', function() return started('MugShotBase64') end)
add('recurso qbx_idcard', function() return started('qbx_idcard') end)
add('recurso qbx_cityhall', function() return started('qbx_cityhall') end)
add('recurso qbx_police', function() return started('qbx_police') end)
add('recurso qbx_vehiclekeys', function() return started('qbx_vehiclekeys') end)
add('recurso qbx_vehicleshop', function() return started('qbx_vehicleshop') end)
add('recurso qbx_garages', function() return started('qbx_garages') end)
add('recurso srv1_garagem', function() return started('srv1_garagem') end)
add('recurso srv1_jobblips', function() return started('srv1_jobblips') end)
add('recurso srv1_ilegal', function() return started('srv1_ilegal') end)

-- ----------------------------------------------------------------- exports
add('export qbx_core:GetPlayer', function() return hasExport('qbx_core', 'GetPlayer') end)
add('export ox_inventory:AddItem', function() return hasExport('ox_inventory', 'AddItem') end)
add('export qbx_idcard:GetMetaLicense', function() return hasExport('qbx_idcard', 'GetMetaLicense') end)
add('export qbx_idcard:CreateMetaLicense', function() return hasExport('qbx_idcard', 'CreateMetaLicense') end)
add('export srv1_documentos:GetCNH', function() return hasExport('srv1_documentos', 'GetCNH') end)
add('export srv1_documentos:EnsureCNH', function() return hasExport('srv1_documentos', 'EnsureCNH') end)
add('export srv1_documentos:HasCategory', function() return hasExport('srv1_documentos', 'HasCategory') end)
add('export srv1_documentos:RevokeCNH', function() return hasExport('srv1_documentos', 'RevokeCNH') end)
add('export qbx_garages:GetGarages', function() return hasExport('qbx_garages', 'GetGarages') end)
add('export qbx_vehicles:CreatePlayerVehicle', function() return hasExport('qbx_vehicles', 'CreatePlayerVehicle') end)
add('export qbx_vehiclekeys:GiveKeys', function() return hasExport('qbx_vehiclekeys', 'GiveKeys') end)
add('export qbx_vehiclekeys:HasKeys', function() return hasExport('qbx_vehiclekeys', 'HasKeys') end)

-- ------------------------------------------------------------------- itens
for _, name in ipairs({ 'id_card', 'passport', 'driver_license', 'weaponlicense', 'lawyerpass' }) do
    add(('item %s no ox_inventory'):format(name), function() return itemExists(name) end)
end
add('item phone no ox_inventory', function() return itemExists('phone') end)
-- F4d: exigidos pelo qbx_prison (fuga); sem eles o prisonbreak estoura em
-- Items().gatecrack.name (nil).
add('item electronickit no ox_inventory', function() return itemExists('electronickit') end)
add('item gatecrack no ox_inventory', function() return itemExists('gatecrack') end)
add('recurso qbx_prison', function() return started('qbx_prison') end)
add('recurso ox_doorlock', function() return started('ox_doorlock') end)
add('recurso qbx_spawn', function() return started('qbx_spawn') end)
add('recurso qbx_properties', function() return started('qbx_properties') end)
add('recurso srv1_hud', function() return started('srv1_hud') end)
add('recurso qbx_radialmenu', function() return started('qbx_radialmenu') end)
add('recurso qbx_medical', function() return started('qbx_medical') end)
add('recurso screenshot-basic', function() return started('screenshot-basic') end)
add('recurso pma-voice', function() return started('pma-voice') end)
add('recurso npwd', function() return started('npwd') end)
add('recurso mri_Qadmin', function() return started('mri_Qadmin') end)
add('recurso qbx_ambulancejob', function() return started('qbx_ambulancejob') end)
add('recurso srv1_hospital_ipl (interior do Pillbox)', function() return started('srv1_hospital_ipl') end)
add('ox_inventory: itens medicos (firstaid/ifaks/painkillers)', function()
    local ok, items = pcall(function() return exports.ox_inventory:Items() end)
    if not ok or type(items) ~= 'table' then return false, 'export Items falhou' end
    local missing = {}
    for _, name in ipairs({ 'bandage', 'firstaid', 'ifaks', 'painkillers' }) do
        if not items[name] then missing[#missing + 1] = name end
    end
    if #missing == 0 then return true end
    return false, ('faltam: %s'):format(table.concat(missing, ', '))
end)
add('banco: tabela mri_qadmin_groups', function() return tableExists('mri_qadmin_groups') end)
add('mri_Qadmin: export HasPerms registrado', function()
    -- perms = nil retorna false sem tocar em jogador: so prova que o export existe
    local ok, ret = pcall(function() return exports.mri_Qadmin:HasPerms(-1, nil) end)
    if not ok then print(('[SELFTEST] HasPerms: %s'):format(tostring(ret))) end
    return ok and ret == false
end)
add('banco: tabela npwd_messages', function() return tableExists('npwd_messages') end)
add('banco: tabela srv1_ig_posts (instagram)', function() return tableExists('srv1_ig_posts') end)
add('banco: tabela srv1_ig_likes (instagram)', function() return tableExists('srv1_ig_likes') end)
add('banco: tabela srv1_ig_comments (instagram)', function() return tableExists('srv1_ig_comments') end)
add('banco: tabela srv1_wa_chats (whatsapp)', function() return tableExists('srv1_wa_chats') end)
add('banco: tabela srv1_wa_messages (whatsapp)', function() return tableExists('srv1_wa_messages') end)

add('recurso srv1_arrancada', function() return started('srv1_arrancada') end)
add('export srv1_arrancada:getTrack', function() return hasExport('srv1_arrancada', 'getTrack') end)
add('export srv1_arrancada:getPoint', function() return hasExport('srv1_arrancada', 'getPoint') end)
add('export srv1_arrancada:getState (mapa)', function() return hasExport('srv1_arrancada', 'getState') end)
add('export srv1_arrancada:getVenue (mapa)', function() return hasExport('srv1_arrancada', 'getVenue') end)
add('recurso srv1_dragclean', function() return started('srv1_dragclean') end)
add('banco: tabela srv1_drag_events', function() return tableExists('srv1_drag_events') end)
add('banco: tabela srv1_drag_entries', function() return tableExists('srv1_drag_entries') end)
add('banco: tabela srv1_drag_runs', function() return tableExists('srv1_drag_runs') end)
add('banco: tabela srv1_drag_points', function() return tableExists('srv1_drag_points') end)
add('banco: tabela srv1_drag_records', function() return tableExists('srv1_drag_records') end)
add('banco: tabela srv1_drag_bets', function() return tableExists('srv1_drag_bets') end)
add('banco: tabela srv1_drag_series', function() return tableExists('srv1_drag_series') end)
add('banco: tabela srv1_drag_traces', function() return tableExists('srv1_drag_traces') end)
add('recurso srv1_oficina', function() return started('srv1_oficina') end)
add('recurso srv1_galpoes', function() return started('srv1_galpoes') end)
add('banco: tabela srv1_galpoes', function() return tableExists('srv1_galpoes') end)
add('banco: tabela srv1_drag_prizes', function() return tableExists('srv1_drag_prizes') end)
add('banco: tabela srv1_shop_builds', function() return tableExists('srv1_shop_builds') end)
add('banco: tabela srv1_shop_purchases', function() return tableExists('srv1_shop_purchases') end)
add('export srv1_oficina:addWear', function() return hasExport('srv1_oficina', 'addWear') end)
add('export srv1_oficina:addResult', function() return hasExport('srv1_oficina', 'addResult') end)
add('banco: tabela srv1_driver_stats', function() return tableExists('srv1_driver_stats') end)
add('banco: tabela srv1_car_stats', function() return tableExists('srv1_car_stats') end)
add('banco: tabela srv1_car_history', function() return tableExists('srv1_car_history') end)
add('banco: tabela srv1_car_market', function() return tableExists('srv1_car_market') end)
add('banco: tabela srv1_car_wagers', function() return tableExists('srv1_car_wagers') end)
add('banco: tabela srv1_shop_owners', function() return tableExists('srv1_shop_owners') end)
add('banco: tabela srv1_shop_ledger', function() return tableExists('srv1_shop_ledger') end)
add('banco: tabela srv1_shop_stock', function() return tableExists('srv1_shop_stock') end)
add('banco: tabela srv1_car_offers', function() return tableExists('srv1_car_offers') end)
add('banco: tabela srv1_workshop_props', function() return tableExists('srv1_workshop_props') end)
add('export srv1_oficina:transferCar', function() return hasExport('srv1_oficina', 'transferCar') end)
add('banco: players.phone_number (npwd)', function()
    local ok, count = pcall(function()
        return MySQL.scalar.await([[SELECT COUNT(*) FROM information_schema.columns
            WHERE table_schema = DATABASE() AND table_name = 'players'
              AND column_name = 'phone_number']])
    end)
    return ok and (count or 0) == 1
end)
add('qbx_medical: export GetPlayerStatus registrado', function()
    -- nao ha jogador no selftest, entao a chamada pode falhar por falta de
    -- player; o que nao pode e falhar com "No such export".
    local ok, err = pcall(function() return exports.qbx_medical:GetPlayerStatus(0) end)
    return ok or not tostring(err):find('No such export')
end)
add('banco: tabela properties', function() return tableExists('properties') end)
add('portas 13/14/15 da prisao no ox_doorlock', function()
    local ok, count = pcall(function()
        return MySQL.scalar.await('SELECT COUNT(*) FROM ox_doorlock WHERE id IN (13,14,15)')
    end)
    return ok and (count or 0) == 3
end)
add('export qbx_prison:JailPlayer', function()
    local ok, fn = pcall(function() return exports['qbx_prison']['JailPlayer'] end)
    return ok and fn ~= nil
end)

-- ------------------------------------------------------------------- banco
add('banco: conexao', function()
    local ok, result = pcall(function() return MySQL.scalar.await('SELECT 1') end)
    return ok and result == 1
end)

for _, name in ipairs({ 'players', 'playerskins', 'player_vehicles', 'player_outfits', 'management_outfits', 'vehicle_financing' }) do
    add(('banco: tabela %s'):format(name), function() return tableExists(name) end)
end

add('banco: pelo menos 1 personagem', function()
    local ok, count = pcall(function() return MySQL.scalar.await('SELECT COUNT(*) FROM players') end)
    return ok and (count or 0) >= 1
end)

-- A garagem depende destas colunas em player_vehicles (qbx_garages usa
-- garage/state e grava depotPrice no store/impound). Sem elas o menu abre
-- vazio ou o spawn estoura.
add('banco: colunas de garagem em player_vehicles', function()
    local missing = {}
    for _, column in ipairs({ 'garage', 'state', 'depotprice' }) do
        local ok, count = pcall(function()
            return MySQL.scalar.await(
                'SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?',
                { 'player_vehicles', column }
            )
        end)
        if not ok or count ~= 1 then missing[#missing + 1] = column end
    end
    if #missing == 0 then return true end
    return false, 'faltando: ' .. table.concat(missing, ', ')
end)

-- -------------------------------------------------------------- F4c.1 CNH
-- "RG nasce, CNH so na prefeitura". As duas regressoes possiveis sao mudas:
-- (1) alguem devolve driver_license ao starterItems e todo personagem novo
-- nasce habilitado; (2) os dois metadados divergem (licenca sem documento ou
-- documento sem permissao). O gate tem que pegar as duas.
add('starterItems sem driver_license (F4c.1)', function()
    local content = LoadResourceFile('qbx_core', 'config/shared.lua')
    if not content then return false, 'nao consegui ler config/shared.lua do qbx_core' end
    if content:find("name = 'driver_license'", 1, true) or content:find('name = "driver_license"', 1, true) then
        return false, 'starterItems voltou a dar CNH; a CNH so sai na prefeitura'
    end
    return true
end)

add('banco: licences.driver espelha metadata.cnh', function()
    local ok, count = pcall(function()
        return MySQL.scalar.await([[
            SELECT COUNT(*) FROM players
            WHERE metadata IS NOT NULL
              AND JSON_EXTRACT(metadata, '$.licences.driver') IS NOT NULL
              AND (JSON_TYPE(JSON_EXTRACT(metadata, '$.cnh')) = 'OBJECT')
                  <> (JSON_EXTRACT(metadata, '$.licences.driver') = TRUE)
        ]])
    end)
    if not ok then return false, 'consulta falhou (metadata em formato inesperado?)' end
    if (count or 0) == 0 then return true end
    return false, ('%d personagem(ns) com licenca fora de sincronia com a CNH'):format(count)
end)

-- ------------------------------------------------------------- permissoes
-- O group.admin precisa de DOIS ACEs diferentes: `command` (o engine libera
-- o comando marcado como restricted) e `admin` (o qbx_core exige em IsOptin
-- antes de executar qualquer comando de admin). Sem `admin` o /optin nao faz
-- nada e o /setjob responde "You are not opted in for admin duty".
-- Ver docs/_lab/f4d-police.md §7.
add('ACE group.admin command', function()
    if IsPrincipalAceAllowed('group.admin', 'command') then return true end
    return false, 'falta "add_ace group.admin command allow" no server.cfg'
end)

add('ACE group.admin admin', function()
    if IsPrincipalAceAllowed('group.admin', 'admin') then return true end
    return false, 'falta "add_ace group.admin admin allow" (/optin nunca libera)'
end)

-- Prova que o add_principal pegou: o txAdmin v8 NAO cria o principal do dono
-- em runtime (so no recipe). Se trocar de PC/licenca, atualizar aqui e no cfg.
local OWNER_LICENSE = 'license2:0123456789abcdef0123456789abcdef01234567'
add('ACE dono em group.admin', function()
    if IsPrincipalAceAllowed('identifier.' .. OWNER_LICENSE, 'command') then return true end
    return false, ('falta "add_principal identifier.%s group.admin"'):format(OWNER_LICENSE)
end)

-- ------------------------------------------------------------------ execucao
local function run()
    local passed, failed = 0, 0

    print(('[SELFTEST] inicio (%s)'):format(GetCurrentResourceName()))

    for i = 1, #checks do
        local check = checks[i]
        local ok, result = pcall(check.fn)

        if ok and result then
            passed = passed + 1
            print(('[SELFTEST] OK    %s'):format(check.label))
        else
            failed = failed + 1
            local detail = (not ok and tostring(result)) or 'falhou'
            print(('[SELFTEST] FALHA %s (%s)'):format(check.label, detail))
        end
    end

    print(('[SELFTEST] resumo: %d/%d ok, %d falha(s), %d jogador(es) online')
        :format(passed, passed + failed, failed, #GetPlayers()))
end

CreateThread(function()
    -- espera os resources terminarem de subir antes de medir
    Wait(5000)
    run()
end)

RegisterCommand('srv1_selftest', function()
    run()
end, true)
