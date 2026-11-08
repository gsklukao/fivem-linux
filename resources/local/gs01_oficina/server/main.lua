-- server/main.lua — le o veiculo do jogador e monta os dados do painel.

CreateThread(function()
    Wait(1500)
    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    print(('[srv1_oficina] v%s carregado — painel e injecao'):format(version))
end)

local function playerData(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if not ok or not p or not p.PlayerData then return nil end

    local ci = p.PlayerData.charinfo or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or '')
    name = name:gsub('^%s+', ''):gsub('%s+$', '')

    return {
        citizenid = p.PlayerData.citizenid,
        name = (name ~= '' and name or 'piloto'),
    }
end

local function decodeMods(raw)
    if not raw or raw == '' then return {} end
    local ok, data = pcall(function() return json.decode(raw) end)
    if ok and type(data) == 'table' then return data end
    return {}
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function buildSpecs(row, build)
    local base = Oficina.vehicles[row.vehicle] or Oficina.fallback
    local mods = decodeMods(row.mods)

    local engine = tonumber(build and build.engine_level) or tonumber(mods.modEngine) or 0
    local turbo = tonumber(build and build.turbo) or (mods.modTurbo and 1 or 0)
    local transmission = tonumber(build and build.transmission) or tonumber(mods.modTransmission) or 0
    local brakes = tonumber(build and build.brakes) or tonumber(mods.modBrakes) or 0
    local suspension = tonumber(build and build.suspension) or tonumber(mods.modSuspension) or 0
    local weightReduction = tonumber(build and build.weight_reduction) or 0
    local tires = (build and build.tires) or 'street'
    local injection = (build and build.injection_map) or 'normal'

    local inj = Oficina.injection[injection] or Oficina.injection.normal
    local grip = Oficina.tireGrip[tires] or 1.0

    local power = base.power * (1.0 + engine * 0.07 + turbo * 0.32 + inj.power)
    local weight = base.weight * (1.0 - weightReduction * 0.04)

    local engineHealth = tonumber(mods.engineHealth) or 1000.0
    local bodyHealth = tonumber(mods.bodyHealth) or 1000.0
    local fuel = tonumber(mods.fuelLevel) or tonumber(row.fuel) or 100.0

    local engineWear = clamp(math.floor((1000.0 - engineHealth) / 10.0), 0, 100)
    local bodyWear = clamp(math.floor((1000.0 - bodyHealth) / 10.0), 0, 100)

    power = power * (1.0 - engineWear * 0.0025)
    local pwr = power / (weight / 1000.0)
    local et = 13.2 * (250.0 / pwr) ^ 0.45 / grip
    local trap = 100.0 + pwr * 0.28

    local suggestions = {}

    if engineWear >= 20 then
        suggestions[#suggestions + 1] = {
            text = ('Motor com %d%% de desgaste: perde potencia e pode quebrar.'):format(engineWear),
            level = 'warn',
        }
    end
    if bodyWear >= 30 then
        suggestions[#suggestions + 1] = {
            text = ('Lataria com %d%% de dano: revisar antes da prova.'):format(bodyWear),
            level = 'warn',
        }
    end
    if fuel < 25 then
        suggestions[#suggestions + 1] = {
            text = ('Combustivel em %.0f%%: abastecer evita falha no meio da bateria.'):format(fuel),
            level = 'warn',
        }
    end
    if tires == 'street' and pwr > 260 then
        suggestions[#suggestions + 1] = {
            text = 'Pneu street limita a tracao nessa potencia. Radial ou slick ganham largada.',
            level = 'info',
        }
    end
    if turbo == 0 and pwr < 300 then
        suggestions[#suggestions + 1] = {
            text = 'Sem turbo: o ganho de potencia e o maior salto por custo nessa faixa.',
            level = 'info',
        }
    end
    if weightReduction < 2 and weight > 1500 then
        suggestions[#suggestions + 1] = {
            text = 'Peso alto para arrancada: reducao de peso melhora ET e frenagem.',
            level = 'info',
        }
    end
    if injection ~= 'race' then
        suggestions[#suggestions + 1] = {
            text = 'Mapa de injecao Corrida rende mais potencia, mas aquece e desgasta mais.',
            level = 'info',
        }
    end
    if #suggestions == 0 then
        suggestions[#suggestions + 1] = {
            text = 'Build equilibrada para a categoria. Foque em consistencia de largada.',
            level = 'ok',
        }
    end

    local dyno = {}
    for rpm = 1000, 7500, 250 do
        local x = (rpm - 1000) / 6500.0
        local curve = 0.45 + 0.55 * math.sin(math.pi * math.min(1.0, x * 0.95))
        dyno[#dyno + 1] = { rpm = rpm, hp = math.floor(power * math.max(0.25, curve)) }
    end

    return {
        vehicle = {
            model = row.vehicle,
            label = base.label,
            plate = row.plate,
            class = base.class,
            drive = base.drive,
        },
        specs = {
            power = math.floor(power + 0.5),
            weight = math.floor(weight + 0.5),
            pwr = tonumber(('%.1f'):format(pwr)),
            et = tonumber(('%.2f'):format(et)),
            trap = math.floor(trap + 0.5),
            grip = grip,
            tire = tires,
        },
        build = {
            engine = engine,
            turbo = turbo,
            transmission = transmission,
            brakes = brakes,
            suspension = suspension,
            weightReduction = weightReduction,
            injection = injection,
        },
        wear = {
            engine = engineWear,
            body = bodyWear,
            fuel = math.floor(fuel + 0.5),
        },
        apply = {
            engine = engine,
            transmission = transmission,
            brakes = brakes,
            suspension = suspension,
            turbo = turbo,
            powerMultiplier = 1.0 + inj.power,
        },
        injection = {
            current = injection,
            options = {
                { id = 'economy', label = Oficina.injection.economy.label },
                { id = 'normal', label = Oficina.injection.normal.label },
                { id = 'race', label = Oficina.injection.race.label },
            },
        },
        suggestions = suggestions,
        dyno = dyno,
    }
end

local function loadVehicle(src, plate)
    local p = playerData(src)
    if not p then return nil, 'jogador invalido' end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    if plate == '' then return nil, 'veiculo invalido' end

    local row = MySQL.single.await(
        'SELECT * FROM player_vehicles WHERE plate = ? AND citizenid = ? LIMIT 1',
        { plate, p.citizenid }
    )
    if not row then return nil, 'esse veiculo nao e seu' end

    local build = MySQL.single.await('SELECT * FROM srv1_shop_builds WHERE plate = ?', { plate })
    return buildSpecs(row, build), nil, p
end

lib.callback.register('srv1_oficina:data', function(src, plate)
    local data, err = loadVehicle(src, plate)
    if not data then return { ok = false, msg = err or 'erro' } end
    data.ok = true
    return data
end)

lib.callback.register('srv1_oficina:apply', function(src, plate)
    local data, err = loadVehicle(src, plate)
    if not data then return { ok = false, msg = err or 'erro' } end
    data.ok = true
    return data
end)

lib.callback.register('srv1_oficina:setInjection', function(src, plate, map)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    map = tostring(map or '')
    if not Oficina.injection[map] then return { ok = false, msg = 'mapa invalido' } end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    local row = MySQL.single.await(
        'SELECT * FROM player_vehicles WHERE plate = ? AND citizenid = ? LIMIT 1',
        { plate, p.citizenid }
    )
    if not row then return { ok = false, msg = 'esse veiculo nao e seu' } end

    MySQL.insert.await([[
        INSERT INTO srv1_shop_builds (plate, citizenid, vehicle, injection_map)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE injection_map = VALUES(injection_map)
    ]], { plate, p.citizenid, row.vehicle, map })

    local data = loadVehicle(src, plate)
    if not data then return { ok = false, msg = 'erro ao recarregar' } end
    data.ok = true
    return data
end)
