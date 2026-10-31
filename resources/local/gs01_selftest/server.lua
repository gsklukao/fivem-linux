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

-- ----------------------------------------------------------------- exports
add('export qbx_core:GetPlayer', function() return hasExport('qbx_core', 'GetPlayer') end)
add('export ox_inventory:AddItem', function() return hasExport('ox_inventory', 'AddItem') end)
add('export qbx_idcard:GetMetaLicense', function() return hasExport('qbx_idcard', 'GetMetaLicense') end)
add('export qbx_idcard:CreateMetaLicense', function() return hasExport('qbx_idcard', 'CreateMetaLicense') end)
add('export srv1_documentos:GetCNH', function() return hasExport('srv1_documentos', 'GetCNH') end)
add('export srv1_documentos:EnsureCNH', function() return hasExport('srv1_documentos', 'EnsureCNH') end)
add('export srv1_documentos:HasCategory', function() return hasExport('srv1_documentos', 'HasCategory') end)

-- ------------------------------------------------------------------- itens
for _, name in ipairs({ 'id_card', 'driver_license', 'weaponlicense', 'lawyerpass' }) do
    add(('item %s no ox_inventory'):format(name), function() return itemExists(name) end)
end
add('item phone no ox_inventory', function() return itemExists('phone') end)

-- ------------------------------------------------------------------- banco
add('banco: conexao', function()
    local ok, result = pcall(function() return MySQL.scalar.await('SELECT 1') end)
    return ok and result == 1
end)

for _, name in ipairs({ 'players', 'playerskins', 'player_vehicles', 'player_outfits', 'management_outfits' }) do
    add(('banco: tabela %s'):format(name), function() return tableExists(name) end)
end

add('banco: pelo menos 1 personagem', function()
    local ok, count = pcall(function() return MySQL.scalar.await('SELECT COUNT(*) FROM players') end)
    return ok and (count or 0) >= 1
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
