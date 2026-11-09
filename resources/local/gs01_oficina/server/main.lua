-- server/main.lua — dados do veiculo, build, desgaste, reparo e upgrade.

math.randomseed(os.time())

CreateThread(function()
    Wait(1500)
    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    print(('[srv1_oficina] v%s carregado — painel, build, pecas e injecao'):format(version))
end)

local PART_ORDER = { 'engine', 'turbo', 'transmission', 'brakes', 'suspension', 'tires' }

local TUNE_ORDER = {
    'ignition', 'mixture', 'boost', 'aeroFront', 'aeroRear',
    'rideHeight', 'camber', 'tirePressure', 'gearRatio', 'finalDrive',
}

local LEVEL_COLUMN = {
    engine = 'engine_level',
    turbo = 'turbo',
    transmission = 'transmission',
    brakes = 'brakes',
    suspension = 'suspension',
}

local function getPlayer(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if not ok or not p or not p.PlayerData then return nil end
    return p
end

local function playerData(src)
    local p = getPlayer(src)
    if not p then return nil end

    local ci = p.PlayerData.charinfo or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or '')
    name = name:gsub('^%s+', ''):gsub('%s+$', '')

    local money = p.PlayerData.money or {}
    local cash = tonumber(money.cash) or 0
    local bank = tonumber(money.bank) or 0

    return {
        citizenid = p.PlayerData.citizenid,
        name = (name ~= '' and name or 'piloto'),
        bank = bank,
        cash = cash,
        money = cash + bank,
    }
end

local function decodeJson(raw, fallback)
    if not raw or raw == '' then return fallback end
    local ok, data = pcall(function() return json.decode(raw) end)
    if ok and type(data) == 'table' then return data end
    return fallback
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function defaultWear()
    return { engine = 0, turbo = 0, transmission = 0, brakes = 0, suspension = 0, tires = 0 }
end

local function loadWear(build)
    local wear = defaultWear()
    local data = decodeJson(build and build.wear, nil)
    if data then
        for k in pairs(wear) do wear[k] = tonumber(data[k]) or 0 end
    end
    return wear
end

local function loadTune(build)
    local tune = {}
    local data = decodeJson(build and build.tune, nil)

    for _, key in ipairs(TUNE_ORDER) do
        local cfg = Oficina.tuning.keys[key]
        tune[key] = 0
        if data and data[key] ~= nil then
            tune[key] = clamp(math.floor(tonumber(data[key]) or 0), cfg.min, cfg.max)
        end
    end

    return tune
end

local function tuneUsed(tune)
    local total = 0
    for _, value in pairs(tune) do total = total + math.abs(value) end
    return total
end

local function saveWear(plate, wear)
    return MySQL.update.await(
        'UPDATE srv1_shop_builds SET wear = ? WHERE plate = ?',
        { json.encode(wear), plate }
    )
end

local function ensureBuild(plate)
    local build = MySQL.single.await('SELECT * FROM srv1_shop_builds WHERE plate = ?', { plate })
    if build then return build end

    local veh = MySQL.single.await('SELECT * FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    if not veh then return nil end

    MySQL.insert.await(
        'INSERT INTO srv1_shop_builds (plate, citizenid, vehicle, wear) VALUES (?, ?, ?, ?)',
        { plate, veh.citizenid, veh.vehicle, json.encode(defaultWear()) }
    )

    return MySQL.single.await('SELECT * FROM srv1_shop_builds WHERE plate = ?', { plate })
end

local function buildSpecs(row, build)
    local base = Oficina.vehicles[row.vehicle]
    if not base then
        return nil, 'modelo nao homologado para a arrancada'
    end

    local mods = decodeJson(row.mods, {})

    local engine = tonumber(build and build.engine_level) or tonumber(mods.modEngine) or 0
    local turbo = tonumber(build and build.turbo) or (mods.modTurbo and 1 or 0)
    local transmission = tonumber(build and build.transmission) or tonumber(mods.modTransmission) or 0
    local brakes = tonumber(build and build.brakes) or tonumber(mods.modBrakes) or 0
    local suspension = tonumber(build and build.suspension) or tonumber(mods.modSuspension) or 0
    local weightReduction = tonumber(build and build.weight_reduction) or 0
    local tires = (build and build.tires) or 'street'
    local injection = (build and build.injection_map) or 'normal'

    local wear = loadWear(build)
    local tune = loadTune(build)
    local tuneSpent = tuneUsed(tune)

    local inj = Oficina.injection[injection] or Oficina.injection.normal
    local grip = Oficina.tireGrip[tires] or 1.0

    local ignition = tune.ignition or 0
    local mixture = tune.mixture or 0
    local boost = turbo > 0 and (tune.boost or 0) or 0
    local aero = (tune.aeroFront or 0) + (tune.aeroRear or 0)

    local powerMult = 1.0 + ignition * 0.020 + mixture * 0.015 + boost * 0.040
    local gripMult = 1.0 + aero * 0.004 + (tune.camber or 0) * 0.003
        - math.abs(tune.tirePressure or 0) * 0.004
        - math.abs(tune.rideHeight or 0) * 0.002
    local dragMult = 1.0 - aero * 0.0025 - math.abs(tune.rideHeight or 0) * 0.001
    local etMult = 1.0 - ((tune.gearRatio or 0) + (tune.finalDrive or 0)) * 0.003
        + aero * 0.002

    local healthEngine = clamp(math.floor((1000.0 - (tonumber(mods.engineHealth) or 1000.0)) / 10.0), 0, 100)
    local healthBody = clamp(math.floor((1000.0 - (tonumber(mods.bodyHealth) or 1000.0)) / 10.0), 0, 100)
    local fuel = tonumber(mods.fuelLevel) or tonumber(row.fuel) or 100.0

    local engineWear = clamp(healthEngine + wear.engine, 0, 100)
    local tireWear = clamp(wear.tires, 0, 100)
    local transWear = clamp(wear.transmission, 0, 100)

    local power = base.power * (1.0 + engine * 0.07 + turbo * 0.32 + inj.power)
    local weight = base.weight * (1.0 - weightReduction * 0.04)

    power = power * (1.0 - engineWear * 0.0025) * powerMult
    grip = grip * (1.0 - tireWear * 0.003) * math.max(0.5, gripMult)

    local pwr = power / (weight / 1000.0)
    local et = (13.2 * (250.0 / pwr) ^ 0.45 / grip) * (1.0 + transWear * 0.001) * etMult
    local trap = (100.0 + pwr * 0.28) * dragMult

    local suggestions = {}

    if engineWear >= 20 then
        suggestions[#suggestions + 1] = {
            text = ('Motor com %d%% de desgaste: perde potencia e pode quebrar.'):format(engineWear),
            level = 'warn',
        }
    end
    if healthBody >= 30 then
        suggestions[#suggestions + 1] = {
            text = ('Lataria com %d%% de dano: revisar antes da prova.'):format(healthBody),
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
    if tireWear >= 30 then
        suggestions[#suggestions + 1] = {
            text = ('Pneu com %d%% de desgaste: o grip cai e o ET sobe.'):format(tireWear),
            level = 'warn',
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

    local parts = {}
    for _, key in ipairs(PART_ORDER) do
        local cfg = Oficina.parts[key]
        local level = key == 'tires' and 0 or (tonumber(build and build[LEVEL_COLUMN[key]]) or 0)
        local w = clamp(wear[key] or 0, 0, 100)

        parts[#parts + 1] = {
            key = key,
            label = cfg.label,
            level = level,
            max = cfg.max,
            wear = math.floor(w + 0.5),
            repairCost = math.floor(w * cfg.repair + 0.5),
            upgradeCost = (LEVEL_COLUMN[key] and level < cfg.max)
                and (cfg.base + cfg.step * level) or nil,
        }
    end

    -- Curva medida de verdade: so existe o que foi gravado por um pull no
    -- dinamometro (dyno_curve). Nada de curva simulada pela potencia de tabela.
    local dyno = {}
    if build and build.dyno_curve and build.dyno_curve ~= '' then
        local ok, decoded = pcall(json.decode, build.dyno_curve)
        if ok and type(decoded) == 'table' then dyno = decoded end
    end

    return {
        vehicle = {
            model = row.vehicle,
            label = base.label,
            plate = row.plate,
            class = base.class,
            drive = base.drive,
        },
        classTarget = Oficina.classTargets[base.class],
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
            body = healthBody,
            fuel = math.floor(fuel + 0.5),
        },
        parts = parts,
        tuning = {
            budget = Oficina.tuning.budget,
            used = tuneSpent,
            keys = (function()
                local list = {}
                for _, key in ipairs(TUNE_ORDER) do
                    local cfg = Oficina.tuning.keys[key]
                    list[#list + 1] = {
                        key = key,
                        label = cfg.label,
                        value = tune[key] or 0,
                        min = cfg.min,
                        max = cfg.max,
                        desc = cfg.desc,
                    }
                end
                return list
            end)(),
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
        dynoCurve = dyno,
    }
end

local function scoreOf(row)
    local races = tonumber(row and row.races) or 0
    local wins = tonumber(row and row.wins) or 0
    local records = tonumber(row and row.records) or 0
    return races + wins * 10 + records * 25
end

local function tierOf(score)
    local label = 'Novato'
    for _, tier in ipairs(Oficina.reputation or {}) do
        if score >= tier.min then label = tier.label end
    end
    return label
end

local function repOf(row)
    local races = tonumber(row and row.races) or 0
    local wins = tonumber(row and row.wins) or 0
    local records = tonumber(row and row.records) or 0
    local score = races + wins * 10 + records * 25

    return {
        races = races,
        wins = wins,
        records = records,
        bestEt = row and tonumber(row.best_et) or nil,
        score = score,
        tier = tierOf(score),
    }
end

local function findShop(shopId)
    for _, shop in ipairs(Oficina.shops or {}) do
        if shop.id == shopId then return shop end
    end
    return Oficina.shops and Oficina.shops[1] or nil
end

local function levelConfig(xp)
    local cfg = Oficina.shopLevels[1]
    for _, level in ipairs(Oficina.shopLevels) do
        if xp >= level.xp then cfg = level end
    end
    return cfg
end

local function levelInfo(owner)
    local xp = tonumber(owner and owner.xp) or 0
    local cfg = levelConfig(xp)
    local nextCfg = nil

    for _, level in ipairs(Oficina.shopLevels) do
        if level.xp > cfg.xp then nextCfg = level break end
    end

    local progress = 100
    if nextCfg then
        progress = clamp(math.floor(((xp - cfg.xp) / (nextCfg.xp - cfg.xp)) * 100.0), 0, 100)
    end

    return {
        level = cfg.level,
        label = cfg.label,
        xp = xp,
        nextXp = nextCfg and nextCfg.xp or nil,
        progress = progress,
        maxStock = cfg.maxStock,
        cut = cfg.cut,
    }
end

local function addShopXp(shopId, amount)
    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shopId })
    if not owner then return end

    local xp = (tonumber(owner.xp) or 0) + amount
    local cfg = levelConfig(xp)

    MySQL.update.await(
        'UPDATE srv1_shop_owners SET xp = ?, level = ? WHERE shop_id = ?',
        { xp, cfg.level, shopId }
    )
end

local function shopState(shopId, src)
    local shop = findShop(shopId)
    if not shop then return nil end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    local p = playerData(src)
    local info = owner and levelInfo(owner) or nil

    return {
        id = shop.id,
        label = shop.label,
        price = shop.price,
        cut = info and info.cut or shop.cut,
        ownerName = owner and owner.owner_name or nil,
        owned = owner ~= nil,
        mine = (owner and p and owner.citizenid == p.citizenid) or false,
        balance = owner and tonumber(owner.balance) or 0,
        level = info and info.level or 0,
        levelLabel = info and info.label or 'Sem dono',
        xp = info and info.xp or 0,
        nextXp = info and info.nextXp or nil,
        progress = info and info.progress or 0,
        maxStock = info and info.maxStock or Oficina.stock.max,
    }
end

local stockEnsured = {}

local function ensureStock(shopId)
    if not shopId or stockEnsured[shopId] then return end

    for part in pairs(Oficina.parts) do
        MySQL.insert.await([[
            INSERT IGNORE INTO srv1_shop_stock (shop_id, part, qty) VALUES (?, ?, ?)
        ]], { shopId, part, Oficina.stock.default })
    end

    stockEnsured[shopId] = true
end

local function stockOf(shopId)
    local map = {}
    local rows = MySQL.query.await(
        'SELECT part, qty FROM srv1_shop_stock WHERE shop_id = ?', { shopId }) or {}

    for _, row in ipairs(rows) do
        map[row.part] = tonumber(row.qty) or 0
    end

    return map
end

local function nearShop(src, shop)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end

    local pos = GetEntityCoords(ped)
    local c = shop.coords
    return #(pos - vec3(c.x, c.y, c.z)) <= 45.0
end

local function creditShop(shopId, amount)
    local shop = findShop(shopId)
    if not shop then return end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if not owner then return end

    local cut = math.floor(amount * (levelInfo(owner).cut or shop.cut or 0.5))
    if cut <= 0 then return end

    MySQL.update.await(
        'UPDATE srv1_shop_owners SET balance = balance + ? WHERE shop_id = ?',
        { cut, shop.id }
    )

    MySQL.insert.await([[
        INSERT INTO srv1_shop_ledger (shop_id, citizenid, kind, amount)
        VALUES (?, ?, 'sale', ?)
    ]], { shop.id, owner.citizenid, cut })
end

local function workshopData(shop, mine)
    local props = MySQL.query.await([[
        SELECT id, kind, model, x, y, z, heading
        FROM srv1_workshop_props
        WHERE shop_id = ?
        ORDER BY id ASC
    ]], { shop.id }) or {}

    local counts = {}
    for _, row in ipairs(props) do
        counts[row.kind] = (counts[row.kind] or 0) + 1
    end

    local catalog = nil
    if mine then
        catalog = {}
        for kind, cfg in pairs(Oficina.workshop.catalog) do
            catalog[#catalog + 1] = {
                kind = kind,
                label = cfg.label,
                price = cfg.price,
                limit = cfg.limit,
                count = counts[kind] or 0,
            }
        end
        table.sort(catalog, function(a, b) return a.price < b.price end)
    end

    return {
        props = props,
        count = #props,
        max = Oficina.workshop.maxProps,
        radius = Oficina.workshop.radius,
        catalog = catalog,
    }
end

local function loadVehicle(src, plate, shopId)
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
    local data, buildErr = buildSpecs(row, build)
    if not data then return nil, buildErr end

    local driverRow = MySQL.single.await(
        'SELECT * FROM srv1_driver_stats WHERE citizenid = ?', { p.citizenid })

    local carRow = MySQL.single.await(
        'SELECT * FROM srv1_car_stats WHERE plate = ?', { plate })

    data.driver = repOf(driverRow)
    data.car = repOf(carRow)
    data.car.owners = tonumber(carRow and carRow.owners) or 1

    -- ET real: melhor tempo gravado pela arrancada (srv1_car_stats.best_et).
    if carRow and carRow.best_et then
        data.specs.et = tonumber(carRow.best_et)
        data.specs.etReal = true
    end

    data.dyno = (build and build.dyno_hp) and {
        hp = tonumber(build.dyno_hp),
        rpm = tonumber(build.dyno_rpm),
        maxRpm = tonumber(build.dyno_max_rpm),
        prevHp = tonumber(build.dyno_prev_hp),
        at = build.dyno_at,
    } or nil

    -- Medida vale mais que estimativa: guardamos as duas e o painel mostra a
    -- real com o rotulo certo. specs.power continua sendo a potencia de tabela
    -- usada nos calculos de ET/trap.
    data.measured = data.dyno ~= nil
    if data.dyno then data.specs.powerMeasured = data.dyno.hp end

    data.history = MySQL.query.await([[
        SELECT kind, detail, created_at FROM srv1_car_history
        WHERE plate = ? ORDER BY id DESC LIMIT 6
    ]], { plate }) or {}

    data.shop = shopState(shopId, src)

    local shop = findShop(shopId)
    if shop then
        ensureStock(shop.id)
        local stock = stockOf(shop.id)

        data.stock = {}
        for _, part in ipairs(PART_ORDER) do
            local cfg = Oficina.parts[part]
            data.stock[#data.stock + 1] = {
                key = part,
                label = cfg.label,
                qty = stock[part] or 0,
                max = (data.shop and data.shop.maxStock) or Oficina.stock.max,
            }
        end
    end

    if shop then
        data.workshop = workshopData(shop, data.shop and data.shop.mine)
    end

    data.money = p.money
    data.moneyCash = p.cash
    data.moneyBank = p.bank
    data.ok = true
    return data, nil, p
end

local function addPurchase(p, plate, kind, part, amount)
    MySQL.insert.await([[
        INSERT INTO srv1_shop_purchases (plate, citizenid, kind, part, amount)
        VALUES (?, ?, ?, ?, ?)
    ]], { plate, p.citizenid, kind, part, amount })
end

lib.callback.register('srv1_oficina:data', function(src, plate, shopId)
    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    return data
end)

lib.callback.register('srv1_oficina:apply', function(src, plate, shopId)
    local shop = findShop(shopId)
    if not shop or not nearShop(src, shop) then
        return { ok = false, msg = 'va ate a oficina' }
    end

    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    return data
end)

lib.callback.register('srv1_oficina:setInjection', function(src, plate, map, shopId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    map = tostring(map or '')
    if not Oficina.injection[map] then return { ok = false, msg = 'mapa invalido' } end

    local shop = findShop(shopId)
    if not shop or not nearShop(src, shop) then
        return { ok = false, msg = 'va ate a oficina' }
    end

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

    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    return data
end)

lib.callback.register('srv1_oficina:repair', function(src, plate, part, shopId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local cfg = Oficina.parts[part]
    if not cfg then return { ok = false, msg = 'peca invalida' } end

    local shop = findShop(shopId)
    if not shop or not nearShop(src, shop) then
        return { ok = false, msg = 'va ate a oficina' }
    end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    local build = ensureBuild(plate)
    if not build then return { ok = false, msg = 'veiculo sem build' } end

    local wear = loadWear(build)
    local cost = math.floor((wear[part] or 0) * cfg.repair + 0.5)
    if cost <= 0 then return { ok = false, msg = 'essa peca nao precisa de reparo' } end

    local ok, cashPaid, bankPaid, missing = Pay.charge(src, cost, 'oficina-reparo')
    if not ok then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    wear[part] = 0
    saveWear(plate, wear)
    addPurchase(p, plate, 'repair', part, cost)

    creditShop(shopId, cost)

    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    data.msg = ('%s reparado por R$ %d (%s)'):format(cfg.label, cost, Pay.describe(cashPaid, bankPaid))
    return data
end)

lib.callback.register('srv1_oficina:upgrade', function(src, plate, part, shopId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local cfg = Oficina.parts[part]
    local column = LEVEL_COLUMN[part]
    if not cfg or not column then return { ok = false, msg = 'peca invalida' } end

    local shop = findShop(shopId)
    if not shop or not nearShop(src, shop) then
        return { ok = false, msg = 'va ate a oficina' }
    end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    local build = ensureBuild(plate)
    if not build then return { ok = false, msg = 'veiculo sem build' } end

    local level = tonumber(build[column]) or 0
    if level >= cfg.max then return { ok = false, msg = 'nivel maximo' } end

    ensureStock(shop.id)
    local stock = stockOf(shop.id)
    if (stock[part] or 0) <= 0 then
        return { ok = false, msg = 'sem estoque dessa peca na oficina' }
    end

    local daily = MySQL.scalar.await([[
        SELECT COUNT(*) FROM srv1_shop_purchases
        WHERE citizenid = ? AND kind = 'upgrade' AND DATE(created_at) = CURDATE()
    ]], { p.citizenid })

    if tonumber(daily) and tonumber(daily) >= Oficina.stock.dailyUpgrades then
        return { ok = false, msg = ('limite diario de %d upgrades'):format(Oficina.stock.dailyUpgrades) }
    end

    local cost = cfg.base + cfg.step * level
    if p.bank < cost then return { ok = false, msg = ('faltam R$ %d no banco'):format(cost - p.bank) } end

    local took = MySQL.update.await([[
        UPDATE srv1_shop_stock SET qty = qty - 1
        WHERE shop_id = ? AND part = ? AND qty > 0
    ]], { shop.id, part })

    if tonumber(took) ~= 1 then
        return { ok = false, msg = 'sem estoque dessa peca na oficina' }
    end

    local ok, cashPaid, bankPaid, missing = Pay.charge(src, cost, 'oficina-upgrade')
    if not ok then
        MySQL.update.await('UPDATE srv1_shop_stock SET qty = qty + 1 WHERE shop_id = ? AND part = ?', { shop.id, part })
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    MySQL.update.await(
        ('UPDATE srv1_shop_builds SET %s = %s + 1 WHERE plate = ?'):format(column, column),
        { plate }
    )
    addPurchase(p, plate, 'upgrade', part, cost)

    creditShop(shopId, cost)
    addShopXp(shop.id, 25)

    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    data.msg = ('%s nivel %d por R$ %d'):format(cfg.label, level + 1, cost)
    return data
end)

-- Chamado pela arrancada ao terminar uma bateria.
exports('addWear', function(plate, runs)
    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    if plate == '' then return false end

    local build = ensureBuild(plate)
    if not build then return false end

    local wear = loadWear(build)
    local inj = Oficina.injection[build.injection_map] or Oficina.injection.normal
    local turbo = tonumber(build.turbo) or 0
    local mult = inj.wear * (tonumber(runs) or 1)

    for _, key in ipairs(PART_ORDER) do
        local per = Oficina.wearPerRun[key] or 0
        if key == 'turbo' and turbo == 0 then per = 0 end
        wear[key] = clamp((wear[key] or 0) + per * mult, 0, 100)
    end

    saveWear(plate, wear)
    return true
end)


-- Chamado pela arrancada ao terminar uma bateria (pode ser chamado por placa).
exports('addResult', function(plate, citizenid, won, et, vehicle)
    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    citizenid = tostring(citizenid or '')
    et = tonumber(et)
    won = won and true or false

    if plate == '' or citizenid == '' then return false end

    local driverBest = MySQL.scalar.await(
        'SELECT best_et FROM srv1_driver_stats WHERE citizenid = ?', { citizenid })
    local carBest = MySQL.scalar.await(
        'SELECT best_et FROM srv1_car_stats WHERE plate = ?', { plate })

    local isRecord = false
    if et then
        isRecord = (not driverBest or et < tonumber(driverBest))
            or (not carBest or et < tonumber(carBest))
    end

    MySQL.insert.await([[
        INSERT INTO srv1_driver_stats (citizenid, races, wins, records, best_et)
        VALUES (?, 1, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            races = races + 1,
            wins = wins + VALUES(wins),
            records = records + VALUES(records),
            best_et = CASE
                WHEN VALUES(best_et) IS NULL THEN best_et
                WHEN best_et IS NULL THEN VALUES(best_et)
                WHEN VALUES(best_et) < best_et THEN VALUES(best_et)
                ELSE best_et END
    ]], { citizenid, won and 1 or 0, isRecord and 1 or 0, et })

    MySQL.insert.await([[
        INSERT INTO srv1_car_stats (plate, races, wins, records, best_et)
        VALUES (?, 1, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            races = races + 1,
            wins = wins + VALUES(wins),
            records = records + VALUES(records),
            best_et = CASE
                WHEN VALUES(best_et) IS NULL THEN best_et
                WHEN best_et IS NULL THEN VALUES(best_et)
                WHEN VALUES(best_et) < best_et THEN VALUES(best_et)
                ELSE best_et END
    ]], { plate, won and 1 or 0, isRecord and 1 or 0, et })

    if won or isRecord then
        MySQL.insert.await([[
            INSERT INTO srv1_car_history (plate, citizenid, kind, detail)
            VALUES (?, ?, ?, ?)
        ]], {
            plate, citizenid,
            isRecord and 'record' or 'win',
            et and ('%.3fs'):format(et) or tostring(vehicle or ''),
        })
    end

    return true
end)


-- ---------------------------------------------------------------- mercado

local function vehicleLabelOf(model)
    local base = Oficina.vehicles[model] or Oficina.fallback
    return base.label
end

local function marketData(src)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local rows = MySQL.query.await([[
        SELECT m.*, c.owners, c.wins AS car_wins, c.records AS car_records, c.best_et,
               d.wins AS seller_wins, d.races AS seller_races
        FROM srv1_car_market m
        LEFT JOIN srv1_car_stats c ON c.plate = m.plate
        LEFT JOIN srv1_driver_stats d ON d.citizenid = m.seller_citizenid
        WHERE m.status = 'active'
        ORDER BY m.id DESC
        LIMIT ?
    ]], { Oficina.market.limit }) or {}

    local listings = {}
    for _, r in ipairs(rows) do
        listings[#listings + 1] = {
            id = tonumber(r.id),
            plate = r.plate,
            vehicle = r.vehicle,
            label = vehicleLabelOf(r.vehicle),
            price = tonumber(r.price),
            description = r.description,
            seller = r.seller_name,
            sellerCitizenid = r.seller_citizenid,
            carWins = tonumber(r.car_wins) or 0,
            carRecords = tonumber(r.car_records) or 0,
            owners = tonumber(r.owners) or 1,
            mine = r.seller_citizenid == p.citizenid,
        }
    end

    local myRows = MySQL.query.await([[
        SELECT id, plate, vehicle, price, description, status, created_at
        FROM srv1_car_market
        WHERE seller_citizenid = ? AND status = 'active'
        ORDER BY id DESC
    ]], { p.citizenid }) or {}

    local mine = {}
    for _, r in ipairs(myRows) do
        mine[#mine + 1] = {
            id = tonumber(r.id),
            plate = r.plate,
            label = vehicleLabelOf(r.vehicle),
            price = tonumber(r.price),
            description = r.description,
        }
    end

    local offerRows = MySQL.query.await([[
        SELECT o.*, l.plate, l.vehicle
        FROM srv1_car_offers o
        JOIN srv1_car_market l ON l.id = o.listing_id
        WHERE l.seller_citizenid = ? AND o.status = 'pending'
        ORDER BY o.id DESC
    ]], { p.citizenid }) or {}

    local offers = {}
    for _, r in ipairs(offerRows) do
        offers[#offers + 1] = {
            id = tonumber(r.id),
            listingId = tonumber(r.listing_id),
            plate = r.plate,
            label = vehicleLabelOf(r.vehicle),
            buyer = r.buyer_name,
            amount = tonumber(r.amount),
        }
    end

    return {
        ok = true,
        money = p.money,
        moneyCash = p.cash,
        moneyBank = p.bank,
        fee = Oficina.market.fee,
        minPrice = Oficina.market.minPrice,
        maxPrice = Oficina.market.maxPrice,
        listings = listings,
        mine = mine,
        offers = offers,
    }
end

lib.callback.register('srv1_oficina:market', function(src)
    return marketData(src)
end)

lib.callback.register('srv1_oficina:marketList', function(src, plate, price, description)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    price = math.floor(tonumber(price) or 0)
    description = tostring(description or ''):sub(1, 120)

    if price < Oficina.market.minPrice or price > Oficina.market.maxPrice then
        return { ok = false, msg = 'preco fora da faixa' }
    end

    local row = MySQL.single.await(
        'SELECT * FROM player_vehicles WHERE plate = ? AND citizenid = ? LIMIT 1',
        { plate, p.citizenid }
    )
    if not row then return { ok = false, msg = 'esse veiculo nao e seu' } end

    local active = MySQL.scalar.await(
        "SELECT COUNT(*) FROM srv1_car_market WHERE plate = ? AND status = 'active'",
        { plate }
    )
    if tonumber(active) and tonumber(active) > 0 then
        return { ok = false, msg = 'esse veiculo ja esta anunciado' }
    end

    MySQL.insert.await([[
        INSERT INTO srv1_car_market (plate, seller_citizenid, seller_name, vehicle, price, description)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], { plate, p.citizenid, p.name, row.vehicle, price, description })

    return marketData(src)
end)

lib.callback.register('srv1_oficina:marketCancel', function(src, id)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local listing = MySQL.single.await('SELECT * FROM srv1_car_market WHERE id = ?', { tonumber(id) })
    if not listing or listing.status ~= 'active' then
        return { ok = false, msg = 'anuncio nao encontrado' }
    end
    if listing.seller_citizenid ~= p.citizenid then
        return { ok = false, msg = 'anuncio de outro jogador' }
    end

    MySQL.update.await("UPDATE srv1_car_market SET status = 'canceled' WHERE id = ?", { listing.id })
    return marketData(src)
end)

local function completeSale(listing, buyerCitizenid, amount)
    local seller = exports.qbx_core:GetPlayerByCitizenId(listing.seller_citizenid)
    if not seller then return false, 'vendedor offline; tente mais tarde' end

    local buyer = exports.qbx_core:GetPlayerByCitizenId(buyerCitizenid)
    if not buyer then return false, 'comprador offline' end

    local ok, cashPaid, bankPaid, missing = Pay.charge(buyer, amount, 'mercado-compra')
    if not ok then return false, ('comprador sem saldo (faltam R$ %d)'):format(missing) end

    local moved = MySQL.update.await(
        'UPDATE player_vehicles SET citizenid = ? WHERE plate = ? AND citizenid = ?',
        { buyerCitizenid, listing.plate, listing.seller_citizenid }
    )

    if tonumber(moved) ~= 1 then
        Pay.refund(buyer, cashPaid, bankPaid, 'mercado-estorno')
        return false, 'o veiculo mudou de dono; compra cancelada'
    end

    MySQL.update.await(
        'UPDATE srv1_shop_builds SET citizenid = ? WHERE plate = ?',
        { buyerCitizenid, listing.plate }
    )

    MySQL.insert.await([[
        INSERT INTO srv1_car_stats (plate, races, wins, records, owners)
        VALUES (?, 0, 0, 0, 2)
        ON DUPLICATE KEY UPDATE owners = owners + 1
    ]], { listing.plate })

    MySQL.update.await([[
        UPDATE srv1_car_market SET status = 'sold', buyer_citizenid = ?, sold_at = NOW()
        WHERE id = ? AND status = 'active'
    ]], { buyerCitizenid, listing.id })

    MySQL.insert.await([[
        INSERT INTO srv1_car_history (plate, citizenid, kind, detail)
        VALUES (?, ?, 'sale', ?)
    ]], { listing.plate, buyerCitizenid, ('R$ %d'):format(amount) })

    local share = math.floor(amount * (1.0 - Oficina.market.fee))
    seller.Functions.AddMoney('bank', share, 'mercado-venda')

    return true, ('%s vendido por R$ %d'):format(vehicleLabelOf(listing.vehicle), amount)
end

lib.callback.register('srv1_oficina:marketBuy', function(src, id)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local listing = MySQL.single.await('SELECT * FROM srv1_car_market WHERE id = ?', { tonumber(id) })
    if not listing or listing.status ~= 'active' then
        return { ok = false, msg = 'anuncio nao encontrado' }
    end
    if listing.seller_citizenid == p.citizenid then
        return { ok = false, msg = 'voce nao compra o proprio carro' }
    end

    local ok, msg = completeSale(listing, p.citizenid, tonumber(listing.price) or 0)
    if not ok then return { ok = false, msg = msg } end

    local data = marketData(src)
    data.msg = msg
    return data
end)

lib.callback.register('srv1_oficina:marketOffer', function(src, id, amount)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local listing = MySQL.single.await('SELECT * FROM srv1_car_market WHERE id = ?', { tonumber(id) })
    if not listing or listing.status ~= 'active' then
        return { ok = false, msg = 'anuncio nao encontrado' }
    end
    if listing.seller_citizenid == p.citizenid then
        return { ok = false, msg = 'voce nao oferta no proprio carro' }
    end

    amount = math.floor(tonumber(amount) or 0)
    if amount < Oficina.market.minPrice or amount > (tonumber(listing.price) or 0) then
        return { ok = false, msg = 'oferta fora da faixa' }
    end

    MySQL.insert.await([[
        INSERT INTO srv1_car_offers (listing_id, buyer_citizenid, buyer_name, amount, status)
        VALUES (?, ?, ?, ?, 'pending')
        ON DUPLICATE KEY UPDATE amount = VALUES(amount), status = 'pending', created_at = NOW()
    ]], { listing.id, p.citizenid, p.name, amount })

    local seller = exports.qbx_core:GetPlayerByCitizenId(listing.seller_citizenid)
    if seller then
        TriggerClientEvent('ox_lib:notify', seller.PlayerData.source, {
            title = 'Mercado',
            description = ('Oferta de R$ %d em %s'):format(amount, vehicleLabelOf(listing.vehicle)),
            type = 'inform',
            duration = 9000,
        })
    end

    local data = marketData(src)
    data.msg = ('oferta de R$ %d enviada'):format(amount)
    return data
end)

lib.callback.register('srv1_oficina:marketRespond', function(src, offerId, accept)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local offer = MySQL.single.await('SELECT * FROM srv1_car_offers WHERE id = ?', { tonumber(offerId) })
    if not offer or offer.status ~= 'pending' then
        return { ok = false, msg = 'oferta nao encontrada' }
    end

    local listing = MySQL.single.await('SELECT * FROM srv1_car_market WHERE id = ?', { offer.listing_id })
    if not listing or listing.status ~= 'active' then
        return { ok = false, msg = 'anuncio nao esta ativo' }
    end
    if listing.seller_citizenid ~= p.citizenid then
        return { ok = false, msg = 'anuncio de outro jogador' }
    end

    if not accept then
        MySQL.update.await("UPDATE srv1_car_offers SET status = 'declined' WHERE id = ?", { offer.id })
        local data = marketData(src)
        data.msg = 'oferta recusada'
        return data
    end

    local ok, msg = completeSale(listing, offer.buyer_citizenid, tonumber(offer.amount) or 0)
    if not ok then return { ok = false, msg = msg } end

    MySQL.update.await("UPDATE srv1_car_offers SET status = 'accepted' WHERE id = ?", { offer.id })
    MySQL.update.await([[
        UPDATE srv1_car_offers SET status = 'declined'
        WHERE listing_id = ? AND id <> ? AND status = 'pending'
    ]], { listing.id, offer.id })

    local data = marketData(src)
    data.msg = msg
    return data
end)

lib.callback.register('srv1_oficina:shopBuy', function(src, shopId, plate)
    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end

    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if owner then return { ok = false, msg = 'essa oficina ja tem dono' } end

    local already = MySQL.scalar.await(
        'SELECT COUNT(*) FROM srv1_shop_owners WHERE citizenid = ?', { p.citizenid })
    if tonumber(already) and tonumber(already) > 0 then
        return { ok = false, msg = 'voce ja tem uma oficina' }
    end

    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina para comprar' } end

    local paid, cashPaid, bankPaid, missing = Pay.charge(src, shop.price, 'oficina-compra')
    if not paid then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    local ok, err = pcall(function()
        return MySQL.insert.await([[
            INSERT INTO srv1_shop_owners (shop_id, citizenid, owner_name)
            VALUES (?, ?, ?)
        ]], { shop.id, p.citizenid, p.name })
    end)

    if not ok then
        Pay.refund(src, cashPaid, bankPaid, 'oficina-estorno')
        return { ok = false, msg = 'falha ao registrar a compra; valor estornado' }
    end

    MySQL.insert.await([[
        INSERT INTO srv1_shop_ledger (shop_id, citizenid, kind, amount)
        VALUES (?, ?, 'purchase', ?)
    ]], { shop.id, p.citizenid, -shop.price })

    local data = loadVehicle(src, plate, shop.id)
    if not data then return { ok = false, msg = 'erro ao recarregar' } end
    data.msg = ('oficina %s comprada por R$ %d'):format(shop.label, shop.price)
    return data
end)

lib.callback.register('srv1_oficina:shopWithdraw', function(src, shopId, plate)
    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end

    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if not owner or owner.citizenid ~= p.citizenid then
        return { ok = false, msg = 'voce nao e o dono' }
    end

    local balance = tonumber(owner.balance) or 0
    if balance <= 0 then return { ok = false, msg = 'caixa vazio' } end
    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina para sacar' } end

    local player = getPlayer(src)
    if not player then return { ok = false, msg = 'jogador invalido' } end

    player.Functions.AddMoney('bank', balance, 'oficina-saque')
    MySQL.update.await('UPDATE srv1_shop_owners SET balance = 0 WHERE shop_id = ?', { shop.id })
    MySQL.insert.await([[
        INSERT INTO srv1_shop_ledger (shop_id, citizenid, kind, amount)
        VALUES (?, ?, 'withdraw', ?)
    ]], { shop.id, p.citizenid, -balance })

    local data = loadVehicle(src, plate, shop.id)
    if not data then return { ok = false, msg = 'erro ao recarregar' } end
    data.msg = ('R$ %d sacados do caixa'):format(balance)
    return data
end)


lib.callback.register('srv1_oficina:setTune', function(src, plate, key, value, shopId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local cfg = Oficina.tuning.keys[key]
    if not cfg then return { ok = false, msg = 'ajuste invalido' } end

    local shop = findShop(shopId)
    if not shop or not nearShop(src, shop) then
        return { ok = false, msg = 'va ate a oficina' }
    end

    value = math.floor(tonumber(value) or 0)
    if value < cfg.min or value > cfg.max then
        return { ok = false, msg = 'valor fora da faixa' }
    end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    local row = MySQL.single.await(
        'SELECT * FROM player_vehicles WHERE plate = ? AND citizenid = ? LIMIT 1',
        { plate, p.citizenid }
    )
    if not row then return { ok = false, msg = 'esse veiculo nao e seu' } end

    local build = ensureBuild(plate)
    if not build then return { ok = false, msg = 'veiculo sem build' } end

    if cfg.requiresTurbo and (tonumber(build.turbo) or 0) == 0 then
        return { ok = false, msg = 'precisa de turbo instalado' }
    end

    local tune = loadTune(build)
    tune[key] = value

    if tuneUsed(tune) > Oficina.tuning.budget then
        return { ok = false, msg = ('orcamento de ajuste estourado (%d/%d)'):format(
            tuneUsed(tune), Oficina.tuning.budget) }
    end

    MySQL.update.await(
        'UPDATE srv1_shop_builds SET tune = ? WHERE plate = ?',
        { json.encode(tune), plate }
    )

    local data, err = loadVehicle(src, plate, shopId)
    if not data then return { ok = false, msg = err or 'erro' } end
    data.msg = ('%s = %+d'):format(cfg.label, value)
    return data
end)


lib.callback.register('srv1_oficina:dynoStart', function(src, plate, shopId)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end
    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina' } end

    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    local row = MySQL.single.await(
        'SELECT * FROM player_vehicles WHERE plate = ? AND citizenid = ? LIMIT 1',
        { plate, p.citizenid }
    )
    if not row then return { ok = false, msg = 'esse veiculo nao e seu' } end

    local cost = Oficina.dyno.cost
    local paid, cashPaid, bankPaid, missing = Pay.charge(src, cost, 'oficina-dyno')
    if not paid then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    local build = ensureBuild(plate)
    if not build then return { ok = false, msg = 'veiculo sem build' } end

    local data, err = buildSpecs(row, build)
    if not data then return { ok = false, msg = err or 'erro' } end

    local power = data.specs.power
    local engine = tonumber(data.build.engine) or 0
    local turbo = tonumber(data.build.turbo) or 0
    local injection = data.build.injection or 'normal'

    -- O pico depende do build (antes era 4250 rpm fixo para todo carro):
    -- motor e turbo empurram o pico para cima, mapa race sobe, economy desce.
    local peakRpm = 3900 + engine * 260 + turbo * 1000
    if injection == 'race' then
        peakRpm = peakRpm + 450
    elseif injection == 'economy' then
        peakRpm = peakRpm - 300
    end
    peakRpm = math.floor((peakRpm + math.random(-60, 60)) / 250 + 0.5) * 250
    peakRpm = math.max(3500, math.min(7000, peakRpm))

    local hp = math.floor(power * (0.97 + math.random() * 0.06) + 0.5)
    local prevHp = tonumber(build.dyno_hp)

    -- Curva de potencia: sobe ate o pico e cai no topo (nao e mais um seno).
    local maxRpm = 7500
    local curve = {}
    for rpm = 1000, maxRpm, 250 do
        local ratio
        if rpm <= peakRpm then
            local x = (rpm - 1000) / math.max(1, peakRpm - 1000)
            ratio = 0.58 + 0.42 * (x ^ 0.8)
        else
            local x = (rpm - peakRpm) / math.max(1, maxRpm - peakRpm)
            ratio = 1.0 - 0.20 * (x ^ 1.6)
        end
        curve[#curve + 1] = { rpm = rpm, hp = math.floor(hp * ratio + 0.5) }
    end

    -- pull mais longo em carro mais forte (5,8 s a 11 s)
    local duration = math.floor(math.min(11000, math.max(5800, 4600 + power * 14)))

    MySQL.update.await([[
        UPDATE srv1_shop_builds
        SET dyno_hp = ?, dyno_rpm = ?, dyno_at = NOW(),
            dyno_curve = ?, dyno_prev_hp = ?, dyno_max_rpm = ?
        WHERE plate = ?
    ]], { hp, peakRpm, json.encode(curve), prevHp, maxRpm, plate })

    creditShop(shop.id, cost)
    addShopXp(shop.id, 10)

    return {
        ok = true,
        hp = hp,
        rpm = peakRpm,
        maxRpm = maxRpm,
        curve = curve,
        duration = duration,
        prevHp = prevHp,
        cost = cost,
        power = data.specs.power,
        msg = ('dinamometro: %d hp @ %d rpm'):format(hp, peakRpm),
    }
end)


lib.callback.register('srv1_oficina:shopRestock', function(src, shopId, part, plate)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end
    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina' } end
    if not Oficina.parts[part] then return { ok = false, msg = 'peca invalida' } end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if not owner or owner.citizenid ~= p.citizenid then
        return { ok = false, msg = 'voce nao e o dono' }
    end

    ensureStock(shop.id)
    local stock = stockOf(shop.id)
    local current = stock[part] or 0
    local maxStock = (levelInfo(owner).maxStock or Oficina.stock.max)
    local add = math.min(Oficina.stock.restockQty, maxStock - current)

    if add <= 0 then return { ok = false, msg = 'estoque cheio' } end

    local cost = add * Oficina.stock.restockCost
    local paid, cashPaid, bankPaid, missing = Pay.charge(src, cost, 'oficina-estoque')
    if not paid then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    MySQL.update.await(
        'UPDATE srv1_shop_stock SET qty = qty + ? WHERE shop_id = ? AND part = ?',
        { add, shop.id, part }
    )

    MySQL.insert.await([[
        INSERT INTO srv1_shop_ledger (shop_id, citizenid, kind, amount)
        VALUES (?, ?, 'restock', ?)
    ]], { shop.id, p.citizenid, -cost })

    addShopXp(shop.id, 5)

    local data = loadVehicle(src, plate, shop.id)
    if not data then return { ok = false, msg = 'erro ao recarregar' } end
    data.msg = ('estoque de %s +%d por R$ %d'):format(Oficina.parts[part].label, add, cost)
    return data
end)

-- Transferencia de dono (mercado/aposta). Nao mexe em dinheiro.
exports('transferCar', function(plate, newCitizenid, reason)
    plate = tostring(plate or ''):gsub('%s+$', ''):upper()
    newCitizenid = tostring(newCitizenid or '')

    if plate == '' or newCitizenid == '' then return false, 'dados invalidos' end

    local row = MySQL.single.await('SELECT * FROM player_vehicles WHERE plate = ?', { plate })
    if not row then return false, 'carro nao encontrado' end
    if row.citizenid == newCitizenid then return false, 'ja e o dono' end

    local listed = MySQL.scalar.await(
        "SELECT COUNT(*) FROM srv1_car_market WHERE plate = ? AND status = 'active'",
        { plate }
    )
    if tonumber(listed) and tonumber(listed) > 0 then
        return false, 'carro anunciado no mercado'
    end

    local moved = MySQL.update.await(
        'UPDATE player_vehicles SET citizenid = ? WHERE plate = ? AND citizenid = ?',
        { newCitizenid, plate, row.citizenid }
    )
    if tonumber(moved) ~= 1 then return false, 'falha ao transferir' end

    MySQL.update.await(
        'UPDATE srv1_shop_builds SET citizenid = ? WHERE plate = ?',
        { newCitizenid, plate }
    )

    MySQL.insert.await([[
        INSERT INTO srv1_car_stats (plate, races, wins, records, owners)
        VALUES (?, 0, 0, 0, 2)
        ON DUPLICATE KEY UPDATE owners = owners + 1
    ]], { plate })

    MySQL.insert.await([[
        INSERT INTO srv1_car_history (plate, citizenid, kind, detail)
        VALUES (?, ?, 'transfer', ?)
    ]], { plate, newCitizenid, tostring(reason or 'transferencia') })

    return true
end)


lib.callback.register('srv1_oficina:shopStatus', function(src, shopId)
    return shopState(shopId, src)
end)


-- ---------------------------------------------------------------- construcao da oficina

lib.callback.register('srv1_oficina:workshopProps', function(src, shopId)
    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end

    local p = playerData(src)
    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    local mine = (owner and p and owner.citizenid == p.citizenid) or false

    local data = workshopData(shop, mine)
    data.ok = true
    data.mine = mine
    data.shopId = shop.id
    data.label = shop.label
    return data
end)

lib.callback.register('srv1_oficina:workshopBuy', function(src, shopId, kind, plate)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end
    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina' } end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if not owner or owner.citizenid ~= p.citizenid then
        return { ok = false, msg = 'so o dono constroi' }
    end

    local cfg = Oficina.workshop.catalog[kind]
    if not cfg then return { ok = false, msg = 'prop invalido' } end

    local total = tonumber(MySQL.scalar.await(
        'SELECT COUNT(*) FROM srv1_workshop_props WHERE shop_id = ?', { shop.id })) or 0
    if total >= Oficina.workshop.maxProps then
        return { ok = false, msg = ('limite de %d props'):format(Oficina.workshop.maxProps) }
    end

    local same = tonumber(MySQL.scalar.await(
        'SELECT COUNT(*) FROM srv1_workshop_props WHERE shop_id = ? AND kind = ?',
        { shop.id, kind })) or 0
    if same >= cfg.limit then
        return { ok = false, msg = ('limite de %d %s'):format(cfg.limit, cfg.label) }
    end

    local coords = GetEntityCoords(GetPlayerPed(src))
    local c = shop.coords
    if #(coords - vec3(c.x, c.y, c.z)) > Oficina.workshop.radius then
        return { ok = false, msg = 'coloque dentro do terreno da oficina' }
    end

    local paid, cashPaid, bankPaid, missing = Pay.charge(src, cfg.price, 'oficina-prop')
    if not paid then
        return { ok = false, msg = ('faltam R$ %d (dinheiro + banco)'):format(missing) }
    end

    local ok, err = pcall(function()
        return MySQL.insert.await([[
            INSERT INTO srv1_workshop_props (shop_id, owner_citizenid, kind, model, x, y, z, heading)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ]], { shop.id, p.citizenid, kind, cfg.model, coords.x, coords.y, coords.z, 0.0 })
    end)

    if not ok then
        Pay.refund(src, cashPaid, bankPaid, 'oficina-prop-estorno')
        return { ok = false, msg = 'falha ao colocar o prop; valor estornado' }
    end

    local data = loadVehicle(src, plate, shop.id)
    if not data then return { ok = false, msg = 'erro ao recarregar' } end
    data.msg = ('%s colocado por R$ %d'):format(cfg.label, cfg.price)
    return data
end)

lib.callback.register('srv1_oficina:workshopRemove', function(src, shopId, id, plate)
    local p = playerData(src)
    if not p then return { ok = false, msg = 'jogador invalido' } end

    local shop = findShop(shopId)
    if not shop then return { ok = false, msg = 'oficina invalida' } end
    if not nearShop(src, shop) then return { ok = false, msg = 'va ate a oficina' } end

    local owner = MySQL.single.await(
        'SELECT * FROM srv1_shop_owners WHERE shop_id = ?', { shop.id })
    if not owner or owner.citizenid ~= p.citizenid then
        return { ok = false, msg = 'so o dono remove' }
    end

    local row = MySQL.single.await(
        'SELECT * FROM srv1_workshop_props WHERE id = ? AND shop_id = ?',
        { tonumber(id), shop.id })
    if not row then return { ok = false, msg = 'prop nao encontrado' } end

    local cfg = Oficina.workshop.catalog[row.kind]
    local refund = cfg and math.floor(cfg.price * Oficina.workshop.refund) or 0

    MySQL.update.await('DELETE FROM srv1_workshop_props WHERE id = ?', { row.id })

    local player = getPlayer(src)
    if player and refund > 0 then
        player.Functions.AddMoney('bank', refund, 'oficina-prop-venda')
    end

    return { ok = true, msg = ('prop removido; R$ %d devolvidos'):format(refund) }
end)
