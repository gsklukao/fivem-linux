-- shared/geometry.lua — matemática do layout paramétrico.
-- bearing: graus a partir do norte, sentido horário (0 = N, 90 = L).
-- GTA usa heading no sentido anti-horário: heading = (360 - bearing) % 360.

Geometry = {}

function Geometry.point(track, d, l, dz)
    local r = math.rad(track.bearing)
    local fx, fy = math.sin(r), math.cos(r)
    local rx, ry = math.cos(r), -math.sin(r)
    return vec3(
        track.origin.x + fx * d + rx * l,
        track.origin.y + fy * d + ry * l,
        track.origin.z + (dz or 0.0)
    )
end

function Geometry.rotation(track)
    return (360.0 - track.bearing) % 360.0
end

function Geometry.distance(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

function Geometry.trackPoint(id, d, l, dz)
    local track = Tracks[id]
    if not track then return nil end
    return Geometry.point(track, d or 0.0, l or 0.0, dz)
end
