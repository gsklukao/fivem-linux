-- Bussola: rumo em graus (0 = norte) + rua e bairro atuais.
-- A consulta de rua e cara, entao roda no maximo a cada
-- Config.Compass.streetInterval ms; o rumo e lido todo tick.

HUD = HUD or {}

HUD.compass = {}

local lastStreetAt = 0
local lastStreet = '—'
local lastZone = '—'

local function readBearing()
    -- GetEntityHeading cresce no sentido anti-horario (0 = norte,
    -- 90 = oeste), entao o rumo de bussola e 360 - heading.
    local bearing = (360.0 - GetEntityHeading(cache.ped)) % 360.0
    return math.floor(bearing + 0.5) % 360
end

local function readPlace()
    local now = GetGameTimer()
    if now - lastStreetAt < Config.Compass.streetInterval then
        return lastStreet, lastZone
    end
    lastStreetAt = now

    local coords = GetEntityCoords(cache.ped)
    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local street = GetStreetNameFromHashKey(streetHash)
    local crossing = GetStreetNameFromHashKey(crossingHash)
    if crossing and crossing ~= '' then
        street = ('%s / %s'):format(street, crossing)
    end

    local zone = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))
    if not zone or zone == '' or zone == 'NULL' then
        zone = GetNameOfZone(coords.x, coords.y, coords.z)
    end

    lastStreet = (street ~= '' and street) or '—'
    lastZone = (zone ~= '' and zone) or '—'
    return lastStreet, lastZone
end

function HUD.compass.read()
    local street, zone = readPlace()

    return {
        bearing = readBearing(),
        street = Config.Compass.showStreet and street or nil,
        zone = Config.Compass.showZone and zone or nil,
    }
end
