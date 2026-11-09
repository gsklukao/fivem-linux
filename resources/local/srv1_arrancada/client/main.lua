-- client/main.lua — menu do piloto e árvore de largada (visual).
-- O tempo é medido no servidor; aqui só desenha e dispara intenção.

local openMenu

local function notify(text, kind)
    lib.notify({
        title = 'Arrancada',
        description = text,
        type = kind or 'inform',
        duration = 7000,
    })
end

local function vehiclePlate()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 then return nil end
    return GetVehicleNumberPlateText(veh)
end

local function vehicleLabel()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then return 'a pe' end

    local model = GetEntityModel(veh)
    local label = GetLabelText(GetDisplayNameFromVehicleModel(model))
    if not label or label == 'NULL' or label == '' then
        return ('modelo %s'):format(model)
    end
    return label
end

local STATUS = {
    draft = 'rascunho',
    entries_open = 'inscricoes abertas',
    entries_closed = 'inscricoes fechadas',
    running = 'em andamento',
    finished = 'encerrado',
}

local function runsText(runs)
    if not runs or #runs == 0 then return 'Chave ainda nao sorteada.' end

    local lines = {}
    for _, r in ipairs(runs) do
        lines[#lines + 1] = ('R%d  %s x %s  [%s]'):format(
            r.round or 0, r.a or 'bye', r.b or 'bye', r.status or '?'
        )
    end
    return table.concat(lines, '\n')
end

local function rankingText(rows)
    if not rows or #rows == 0 then return 'Sem pontos ainda.' end

    local lines = {}
    for i, r in ipairs(rows) do
        lines[#lines + 1] = ('%d. %s — %d pts'):format(i, r.name or '?', tonumber(r.points) or 0)
    end
    return table.concat(lines, '\n')
end

local function recordsText(rows)
    if not rows or #rows == 0 then return 'Sem recorde ainda.' end

    local lines = {}
    for i, r in ipairs(rows) do
        lines[#lines + 1] = ('%d. %s — %.3fs (%.0f km/h)'):format(
            i, r.name or '?', tonumber(r.et) or 0, tonumber(r.trap) or 0
        )
    end
    return table.concat(lines, '\n')
end

openMenu = function()
    local s = lib.callback.await('srv1_arrancada:state', false)
    if not s then
        notify('Nenhum evento ativo. Fale com o staff.', 'error')
        return
    end

    local options = {
        {
            title = ('Evento #%d'):format(s.id),
            description = ('%s | %s | %s | %d inscritos'):format(
                s.track, s.mode, STATUS[s.status] or s.status, s.entries
            ),
            icon = 'flag-checkered',
            readOnly = true,
        },
    }

    if s.status == 'entries_open' and not s.mine then
        options[#options + 1] = {
            title = 'Inscrever-se',
            description = 'Entra na chave com o veiculo atual',
            icon = 'user-plus',
            onSelect = function()
                CreateThread(function()
                    local ok, msg = lib.callback.await('srv1_arrancada:join', false, vehicleLabel(), vehiclePlate())
                    notify(msg or (ok and 'inscrito' or 'falhou'), ok and 'success' or 'error')
                    if ok then openMenu() end
                end)
            end,
        }
    elseif s.mine and s.status == 'entries_open' then
        options[#options + 1] = {
            title = 'Sair da inscricao',
            description = ('Inscrito como %s'):format(s.mine.name),
            icon = 'user-minus',
            onSelect = function()
                CreateThread(function()
                    local ok, msg = lib.callback.await('srv1_arrancada:leave', false)
                    notify(msg or (ok and 'fora' or 'falhou'), ok and 'success' or 'error')
                    if ok then openMenu() end
                end)
            end,
        }
    end

    if s.mine then
        options[#options + 1] = {
            title = ('Inscrito: %s'):format(s.mine.name),
            description = s.mine.vehicle or 'veiculo n/d',
            icon = 'id-card',
            readOnly = true,
        }
    end

    if s.status == 'running' and s.canWager then
        local w = s.wager
        local title = 'Apostar o carro'
        local desc = 'Os dois colocam o carro na mesa; o vencedor leva o do perdedor.'

        if w then
            if w.status == 'ready' then
                title = 'Aposta de carro fechada'
                desc = 'Os dois carros estao na mesa.'
            elseif w.myAccepted then
                title = 'Aguardando o adversario'
                desc = 'Seu carro esta na mesa.'
            end
        end

        options[#options + 1] = {
            title = title,
            description = desc,
            icon = 'car',
            readOnly = w and w.status == 'ready' or false,
            onSelect = function()
                CreateThread(function()
                    if w and w.myAccepted then
                        notify('Voce ja aceitou. Aguarde o adversario.', 'inform')
                        return
                    end

                    local confirm = lib.alertDialog({
                        header = 'Apostar o carro',
                        content = 'Se perder, o seu carro vai para o vencedor. Confirmar?',
                        centered = true,
                        cancel = true,
                    })
                    if confirm ~= 'confirm' then return end

                    local ok, msg = lib.callback.await('srv1_arrancada:wager', false)
                    notify(msg or (ok and 'ok' or 'falhou'), ok and 'success' or 'error')
                    if ok then openMenu() end
                end)
            end,
        }
    end

    if s.runs and #s.runs > 0 then
        options[#options + 1] = {
            title = 'Ver chave',
            description = ('%d bateria(s)'):format(#s.runs),
            icon = 'sitemap',
            onSelect = function()
                lib.alertDialog({
                    header = 'Chave',
                    content = runsText(s.runs),
                    centered = true,
                    cancel = true,
                })
            end,
        }
    end

    options[#options + 1] = {
        title = 'Ranking',
        description = 'Pontuacao geral',
        icon = 'trophy',
        onSelect = function()
            CreateThread(function()
                local rows = lib.callback.await('srv1_arrancada:ranking', false)
                lib.alertDialog({
                    header = 'Ranking',
                    content = rankingText(rows),
                    centered = true,
                    cancel = true,
                })
            end)
        end,
    }

    options[#options + 1] = {
        title = 'Recordes',
        description = ('%s / %s'):format(s.track, s.class),
        icon = 'stopwatch',
        onSelect = function()
            CreateThread(function()
                local rows = lib.callback.await('srv1_arrancada:records', false, s.track, s.class)
                lib.alertDialog({
                    header = ('Recordes %s'):format(s.track),
                    content = recordsText(rows),
                    centered = true,
                    cancel = true,
                })
            end)
        end,
    }

    if s.isStaff then
        options[#options + 1] = {
            title = 'Comandos de staff',
            description = 'criar, abrir, parear, chamar, iniciar',
            icon = 'shield-halved',
            onSelect = function()
                lib.alertDialog({
                    header = 'Staff',
                    content = table.concat({
                        '/arr criar <lsia|sandy> <solo|duel|test> [classe]',
                        '/arr abrir',
                        '/arr fechar',
                        '/arr parear',
                        '/arr chamar',
                        '/arr iniciar',
                        '/arr cancelar',
                        '/arr chave',
                        '/arr ranking',
                        '/arr recordes [pista] [classe]',
                        '/arr diag',
                    }, '\n'),
                    centered = true,
                    cancel = true,
                })
            end,
        }
    end

    lib.registerContext({
        id = 'srv1_arrancada_menu',
        title = ('Arrancada — %s'):format(s.track),
        options = options,
    })
    lib.showContext('srv1_arrancada_menu')
end

RegisterNetEvent('srv1_arrancada:menu', function()
    CreateThread(function()
        openMenu()
    end)
end)

RegisterNetEvent('srv1_arrancada:tree', function(delay)
    SendNUIMessage({ type = 'tree', delay = math.max(0, delay or 0) })
end)

RegisterNetEvent('srv1_arrancada:treeAbort', function()
    SendNUIMessage({ type = 'treeAbort' })
end)

-- Coloca o jogador (ou o carro em que esta) num ponto da pista.
-- laneKey ('a'/'b') usa track.lanes; sem lane, usa d/l do argumento.
local function placeOnTrack(trackId, d, l, laneKey)
    local track = Tracks[trackId]
    local lane = track and track.lanes and laneKey and track.lanes[laneKey] or nil
    local dd = lane and lane.d or d or 0.0
    local ll = lane and lane.l or l or 0.0

    local ok, p = pcall(function()
        return Geometry.trackPoint(trackId, dd, ll)
    end)
    if not ok or not p then return false end

    local rot = Geometry.rotation(track or { bearing = 0.0 })
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    local ent = veh ~= 0 and veh or ped

    SetEntityCoords(ent, p.x, p.y, p.z + 0.5, false, false, false, false)
    SetEntityHeading(ent, rot)

    if veh ~= 0 then
        SetEntityVelocity(veh, 0.0, 0.0, 0.0)
        SetVehicleOnGroundProperly(veh)
    end

    return true
end

RegisterNetEvent('srv1_arrancada:tp', function(trackId, d, l)
    if not placeOnTrack(trackId, d, l) then
        notify('Nao consegui pegar a posicao da pista.', 'error')
        return
    end
    notify('Posicione o carro na faixa. Aguarde a arvore.', 'inform')
end)

-- Posicionamento de largada (usado por Timing.begin e pelo teste de pista).
RegisterNetEvent('srv1_arrancada:place', function(trackId, laneKey)
    if not placeOnTrack(trackId, nil, nil, laneKey) then return end
    TriggerServerEvent('srv1_arrancada:placed', trackId, laneKey)
end)

TriggerEvent('chat:addSuggestion', '/arr', 'Menu da arrancada / comandos de staff')
