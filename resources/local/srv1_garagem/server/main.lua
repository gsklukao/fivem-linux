-- srv1_garagem — atalho de laboratorio para testar a garagem (F4f).
--
-- Nao e loja de veiculos: cria a linha em player_vehicles com state = GARAGED
-- para o carro aparecer na garagem e poder ser retirado/guardado. A loja
-- (qbx_vehicleshop) e as chaves (qbx_vehiclekeys) entram nas proximas partes
-- da F4f.
--
-- Uso (no jogo, admin de plantao):
--   /darcarro sultan                  -> cria na pillboxgarage (placa GSLxxxx)
--   /darcarro sultan paleto           -> cria na garagem de Paleto
--   /darcarro sultan pillboxgarage ABC1D23  -> placa escolhida
--   /darcarro police police           -> cria na garagem da PM (precisa job police)
--
-- Em producao o comando fica DESLIGADO (shared/config.lua, AdminCommands =
-- false): o veiculo entra pela loja (qbx_vehicleshop). Ligue so numa janela
-- de teste e desligue depois. O resource segue no server.cfg porque o gate
-- baixo custo nao justifica tirar/colocar ensure a cada teste.
--
-- Regra do projeto: valida tudo no servidor (modelo, garagem, dono) e nunca
-- confia no cliente. Ver docs/_lab/regra-cliente-servidor.md.

---@param source Source
---@param message string
---@param kind? 'inform'|'success'|'error'
local function notify(source, message, kind)
    exports.qbx_core:Notify(source, message, kind or 'inform')
end

if not Config.AdminCommands then return end

lib.addCommand('darcarro', {
    help = 'Cria um veiculo seu na garagem (admin). Ex.: /darcarro sultan pillboxgarage ABC1D23',
    params = {
        { name = 'modelo', help = 'Modelo (spawn name, ex.: sultan)', type = 'string' },
        { name = 'garagem', help = 'Garagem de destino (default: pillboxgarage)', type = 'string', optional = true },
        { name = 'placa', help = 'Placa (1-8 letras/numeros; default: padrao do servidor)', type = 'string', optional = true },
    },
    restricted = 'group.admin',
}, function(source, args)
    -- mesma tranca do qbx_core: admin so age de plantao
    if not exports.qbx_core:IsOptin(source) then
        return notify(source, 'Voce precisa estar de plantao como admin (/optin).', 'error')
    end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then
        return notify(source, 'Personagem ainda nao carregou.', 'error')
    end

    local model = args.modelo:lower()
    local garageName = args.garagem or Config.DefaultGarage

    local vehicles = exports.qbx_core:GetVehiclesByName()
    if not vehicles[model] then
        return notify(source, ('Modelo "%s" nao existe em qbx_vehicles:GetVehiclesByName().'):format(model), 'error')
    end

    local garages = exports.qbx_garages:GetGarages()
    local garage = garages[garageName]
    if not garage then
        return notify(source, ('Garagem "%s" nao existe (config/server.lua do qbx_garages).'):format(garageName), 'error')
    end

    -- garagem de job/gang: mesma checagem do menu (aceita string, array ou hash)
    if garage.groups and not exports.qbx_core:HasPrimaryGroup(source, garage.groups) then
        return notify(source, ('Voce nao tem o job/gang exigido pela garagem "%s".'):format(garage.label or garageName), 'error')
    end

    -- Placa opcional: valida formato e unicidade no servidor (o
    -- CreatePlayerVehicle so gera placa sozinho quando props.plate e nil).
    local plate
    if args.placa then
        plate = (args.placa:upper():gsub('%s+', ''))
        if #plate < 1 or #plate > 8 or not plate:match('^[A-Z0-9]+$') then
            return notify(source, 'Placa invalida: use de 1 a 8 letras/numeros (ex.: ABC1D23).', 'error')
        end
        if exports.qbx_vehicles:DoesPlayerVehiclePlateExist(plate) then
            return notify(source, ('A placa "%s" ja existe em player_vehicles.'):format(plate), 'error')
        end
    end

    local vehicleId, err = exports.qbx_vehicles:CreatePlayerVehicle({
        citizenid = player.PlayerData.citizenid,
        model = model,
        garage = garageName,
        props = plate and { plate = plate } or nil,
    })

    if not vehicleId then
        return notify(source, ('Falha ao criar o veiculo: %s'):format(err and err.code or 'desconhecido'), 'error')
    end

    print(('[srv1_garagem] %s (char %s) criou %s id=%s na garagem %s')
        :format(GetPlayerName(source), player.PlayerData.citizenid, model, vehicleId, garageName))

    notify(source, ('%s criado (id %s) em %s. Abra a garagem e clique em Retirar.')
        :format(vehicles[model].name or model, vehicleId, garage.label or garageName), 'success')
end)
