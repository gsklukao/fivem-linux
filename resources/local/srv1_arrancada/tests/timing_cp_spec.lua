-- tests/timing_cp_spec.lua — checkpoint bloqueia a chegada ate ser passado.
-- Roda offline: lua5.4 tests/timing_cp_spec.lua

Arrancada = {
    greenDelay = function() return 1000 end,
    timing = { poll = 25, startLine = 1.0, maxRun = 30.0, maxRt = 5.0 },
}
TriggerClientEvent = function() end
RegisterNetEvent = function() end
CreateThread = function() end
GetGameTimer = function() return 0 end
GetPlayerPed = function() return 0 end

assert(loadfile('server/timing.lua'))()

local track = {
    origin = { x = 0.0, y = 0.0, z = 0.0 },
    bearing = 0.0,
    distance = 100.0,
    checkpoints = { { d = 50.0, l = 0.0, radius = 20.0 } },
}

local lane = { t = 0, cp = 1, trace = {} }
local a = { track = track, greenAt = 0 }

local function sample(along, lat, t)
    Timing.sample(a, lane, { t = t, along = along, lat = lat or 0.0 })
end

-- 1) Passar longe do checkpoint nao destrava a chegada.
sample(10.0, 0.0, 100)
sample(90.0, 60.0, 200)
assert(lane.cp == 1, 'checkpoint nao deveria contar (passou a 60 m)')
sample(101.0, 60.0, 300)
assert(lane.finishAt == nil, 'chegada nao pode valer sem checkpoint')

-- 2) Passar dentro do raio conta o checkpoint e libera a chegada.
lane = { t = 0, cp = 1, trace = {} }
sample(10.0, 0.0, 400)
sample(50.0, 5.0, 500)
assert(lane.cp == 2, 'checkpoint deveria contar dentro do raio')
sample(101.0, 5.0, 600)
assert(lane.finishAt ~= nil, 'chegada deveria valer depois do checkpoint')

-- 3) Sem checkpoints, comportamento antigo (chegada direta).
lane = { t = 0, cp = 1, trace = {} }
a.track = { origin = track.origin, bearing = 0.0, distance = 100.0 }
sample(101.0, 0.0, 700)
assert(lane.finishAt ~= nil, 'sem checkpoint a chegada deve contar')

print('OK — checkpoint, chegada e fallback sem checkpoint')
