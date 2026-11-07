-- srv1_whatsapp — WhatsApp local do srv1.
--
-- App interno do celular (npwd): conversas 1:1, texto, foto, confirmação de
-- leitura e chamada de voz pelo canal do pma-voice (o mesmo motor que o app
-- de telefone do npwd usa). Nada sai para a internet além da foto, que usa o
-- upload do próprio celular (Fivemanage, via screenshot-basic).
--
--   NUI --fetch('https://npwd/srv1Whatsapp')--> bridge (npwd, srv1_whatsapp.lua)
--        --TriggerServerEvent('srv1_whatsapp:req')--> aqui
--        <--TriggerClientEvent('srv1_whatsapp:res')--
--        <--TriggerClientEvent('srv1_whatsapp:push')-- (mensagem/chamada/presenca)
--
-- Regra do projeto: o cliente manda intencao; identidade, autoria, limites,
-- quem esta online e o canal da chamada sao decididos aqui. Nunca devolvemos
-- citizenid de outro jogador para a NUI.

local PREFIX = 'srv1_wa_'
local MAX_BODY = 900
local PAGE = 40
local MAX_CHATS = 50
local RING_MS = 45000
local CHANNEL_BASE = 100000 -- npwd usa o source do jogador como canal; 100k+ nao colide
local MAX_IMAGE_BYTES = 4 * 1024 * 1024

local IMAGE_PREFIXES = {
    'https://r2.fivemanage.com/',
    'https://i.fivemanage.com/',
}

local online = {}   -- [citizenid] = source
local bySource = {} -- [source] = citizenid
local lastAction = {}

local calls = {}    -- [callId] = { id, chatId, channel, state, caller{...}, callee{...} }
local callByCi = {} -- [citizenid] = callId
local callSeq = 0

-- ---------------------------------------------------------------- utilidades

--- MySQL pode devolver 0/1 como numero ou string; normaliza.
---@param v any
---@return boolean
local function truthy(v)
    return v == 1 or v == true or v == '1'
end

---@param source number
---@return table|nil
local function getPlayer(source)
    local ok, player = pcall(function()
        return exports.qbx_core:GetPlayer(source)
    end)
    if not ok or not player or not player.PlayerData then return nil end
    return player
end

---@param player table
---@return string citizenid
---@return string nome exibido
local function identity(player)
    local data = player.PlayerData
    local ci = data.charinfo or {}
    local nome = ((ci.firstname or '') .. ' ' .. (ci.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    if nome == '' then nome = GetPlayerName(data.source) or 'morador' end
    return data.citizenid, nome:sub(1, 60)
end

---@param charinfo any
---@return string
local function nameFromCharinfo(charinfo)
    local data = charinfo
    if type(data) == 'string' then
        local ok, decoded = pcall(function() return json.decode(data) end)
        data = ok and decoded or {}
    end
    if type(data) ~= 'table' then return 'morador' end
    local nome = ((data.firstname or '') .. ' ' .. (data.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    if nome == '' then return 'morador' end
    return nome:sub(1, 60)
end

---@param citizenid string
---@param kind string
---@param ms integer
---@return boolean
local function throttled(citizenid, kind, ms)
    local now = GetGameTimer()
    local entry = lastAction[citizenid]
    if not entry then
        entry = {}
        lastAction[citizenid] = entry
    end
    if entry[kind] and (now - entry[kind]) < ms then return true end
    entry[kind] = now
    return false
end

---@param text any
---@param max integer
---@return string|nil
local function cleanText(text, max)
    if type(text) ~= 'string' then return nil end
    text = text:gsub('[\r\n\t]', ' '):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if text == '' or #text > max then return nil end
    return text
end

---@param url any
---@return string|nil
local function cleanImageUrl(url)
    if type(url) ~= 'string' or #url > 512 then return nil end
    for _, prefix in ipairs(IMAGE_PREFIXES) do
        if url:sub(1, #prefix) == prefix then return url end
    end
    return nil
end

---@param raw any
---@return string|nil
local function normalizePhone(raw)
    if type(raw) ~= 'string' then return nil end
    local digits = raw:gsub('%D', '')
    if #digits < 7 or #digits > 11 then return nil end
    return digits
end

local function push(source, payload)
    if source then TriggerClientEvent('srv1_whatsapp:push', source, payload) end
end

---@param citizenid string
---@param payload table
---@return boolean enviado
local function pushCi(citizenid, payload)
    local src = online[citizenid]
    if not src then return false end
    push(src, payload)
    return true
end

---@param ci string
local function isOnline(ci)
    return online[ci] ~= nil
end

-- ---------------------------------------------------------------- base64

local B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local B64MAP = {}
for i = 1, #B64 do B64MAP[B64:sub(i, i)] = i - 1 end

---@param s string
---@return string binario
local function base64Decode(s)
    s = s:gsub('[^%w%+/=]', '')
    local out = {}
    for i = 1, #s, 4 do
        local c1, c2, c3, c4 = s:byte(i, i + 3)
        local v1 = c1 and B64MAP[string.char(c1)]
        local v2 = c2 and B64MAP[string.char(c2)]
        if v1 and v2 then
            local v3 = (c3 and c3 ~= 61) and B64MAP[string.char(c3)] or 0
            local v4 = (c4 and c4 ~= 61) and B64MAP[string.char(c4)] or 0
            local n = v1 * 262144 + v2 * 4096 + v3 * 64 + v4
            out[#out + 1] = string.char((n >> 16) & 255, (n >> 8) & 255, n & 255)
        end
    end
    return table.concat(out)
end

-- ---------------------------------------------------------------- foto

--- Tira screenshot do jogador e sobe para o Fivemanage (mesmo token do npwd).
---@param source number
---@param cb fun(url: string|nil, err: string|nil)
local function captureAndUpload(source, cb)
    local token = GetConvar('SCREENSHOT_BASIC_TOKEN', '')
    if token == '' then return cb(nil, 'foto desligada: falta SCREENSHOT_BASIC_TOKEN') end

    local done = false
    local function finish(url, err)
        if done then return end
        done = true
        cb(url, err)
    end

    SetTimeout(20000, function() finish(nil, 'a camera demorou demais') end)

    local ok, err = pcall(function()
        exports['screenshot-basic'].requestClientScreenshot(source, {
            encoding = 'jpg',
            quality = 0.8,
        }, function(errShot, data)
            if errShot then return finish(nil, tostring(errShot)) end
            if type(data) ~= 'string' or #data < 2048 then
                return finish(nil, 'captura vazia')
            end

            local bin = base64Decode((data:gsub('^data:[^,]*,', '')))
            if #bin < 1024 then return finish(nil, 'captura invalida') end
            if #bin > MAX_IMAGE_BYTES then return finish(nil, 'foto grande demais') end

            local boundary = '----srv1wa' .. tostring(math.random(100000, 999999))
            local body = table.concat({
                '--', boundary, '\r\n',
                'Content-Disposition: form-data; name="image"; filename="chat.jpg"\r\n',
                'Content-Type: image/jpeg\r\n\r\n',
                bin,
                '\r\n--', boundary, '--\r\n',
            })

            PerformHttpRequest('https://api.fivemanage.com/api/image', function(code, text)
                if code ~= 200 then return finish(nil, ('upload falhou (http %s)'):format(code)) end
                local decoded
                local okJson = pcall(function() decoded = json.decode(text or '') end)
                if not okJson or type(decoded) ~= 'table' then return finish(nil, 'resposta do upload invalida') end
                local url = cleanImageUrl(decoded.url)
                if not url then return finish(nil, 'upload devolveu uma url nao permitida') end
                finish(url, nil)
            end, 'POST', body, {
                ['Authorization'] = token,
                ['Content-Type'] = 'multipart/form-data; boundary=' .. boundary,
            })
        end)
    end)

    if not ok then finish(nil, 'screenshot-basic indisponivel: ' .. tostring(err)) end
end

-- ---------------------------------------------------------------- conversas

--- Par ordenado: o menor citizenid vira `a` (1 conversa por par).
---@param ci1 string
---@param ci2 string
---@return string a
---@return string b
local function orderPair(ci1, ci2)
    if ci1 < ci2 then return ci1, ci2 end
    return ci2, ci1
end

---@param chatId integer|string
---@param me string
---@return table|nil
local function getChat(chatId, me)
    chatId = tonumber(chatId)
    if not chatId then return nil end
    return MySQL.single.await(([[
        SELECT id, a_citizenid, b_citizenid, a_name, b_name, UNIX_TIMESTAMP(last_at) AS at
        FROM %schats
        WHERE id = ? AND (a_citizenid = ? OR b_citizenid = ?)
        LIMIT 1
    ]]):format(PREFIX), { chatId, me, me })
end

---@param chat table
---@param me string
---@return table peer { citizenid, name, phone }
local function peerOf(chat, me)
    local peerCi = chat.a_citizenid == me and chat.b_citizenid or chat.a_citizenid
    local peerName = chat.a_citizenid == me and chat.b_name or chat.a_name
    local phone = MySQL.scalar.await('SELECT phone_number FROM players WHERE citizenid = ? LIMIT 1', { peerCi })
    return { citizenid = peerCi, name = peerName, phone = phone or '' }
end

---@param chat table
---@param me string
---@return table
local function chatSummary(chat, me)
    local peer = peerOf(chat, me)
    local last = MySQL.single.await(([[
        SELECT m.body, m.image_url, (m.sender_citizenid = ?) AS mine
        FROM %smessages m
        WHERE m.chat_id = ?
        ORDER BY m.id DESC
        LIMIT 1
    ]]):format(PREFIX), { me, chat.id }) or {}
    local unread = tonumber(MySQL.scalar.await(([[
        SELECT COUNT(*) FROM %smessages
        WHERE chat_id = ? AND sender_citizenid <> ? AND read_at IS NULL
    ]]):format(PREFIX), { chat.id, me })) or 0

    return {
        id = chat.id,
        name = peer.name,
        phone = peer.phone,
        at = chat.at,
        lastBody = last.body or '',
        lastImage = last.image_url or '',
        lastMine = truthy(last.mine),
        unread = unread,
        online = isOnline(peer.citizenid),
    }
end

---@param me string
---@return table
local function listChats(me)
    local rows = MySQL.query.await(([[
        SELECT id, a_citizenid, b_citizenid, a_name, b_name, UNIX_TIMESTAMP(last_at) AS at
        FROM %schats
        WHERE a_citizenid = ? OR b_citizenid = ?
        ORDER BY last_at DESC
        LIMIT ?
    ]]):format(PREFIX), { me, me, MAX_CHATS }) or {}

    local out = {}
    for i = 1, #rows do
        out[i] = chatSummary(rows[i], me)
    end
    return { chats = out }
end

---@param me string
---@param chatId integer
---@param before integer|nil
---@return table
local function loadMessages(me, chatId, before)
    local chat = getChat(chatId, me)
    if not chat then return nil end

    local params = { me, chat.id }
    local extra = ''
    if type(before) == 'number' and before > 0 then
        extra = ' AND id < ?'
        params[#params + 1] = math.floor(before)
    end
    params[#params + 1] = PAGE + 1

    local rows = MySQL.query.await(([[
        SELECT id, body, image_url, UNIX_TIMESTAMP(created_at) AS at,
               (sender_citizenid = ?) AS mine, (read_at IS NOT NULL) AS seen
        FROM %smessages
        WHERE chat_id = ?%s
        ORDER BY id DESC
        LIMIT ?
    ]]):format(PREFIX, extra), params) or {}

    local hasMore = #rows > PAGE
    if hasMore then rows[PAGE + 1] = nil end

    local items = {}
    for i = #rows, 1, -1 do
        local row = rows[i]
        items[#items + 1] = {
            id = row.id,
            body = row.body or '',
            image = row.image_url or '',
            at = row.at,
            mine = truthy(row.mine),
            seen = truthy(row.seen),
        }
    end

    return {
        chat = chatSummary(chat, me),
        messages = items,
        hasMore = hasMore,
    }
end

---@param me string
---@param otherCi string
---@return integer|nil
local function findChatId(me, otherCi)
    local a, b = orderPair(me, otherCi)
    return tonumber(MySQL.scalar.await(('SELECT id FROM %schats WHERE a_citizenid = ? AND b_citizenid = ? LIMIT 1'):format(PREFIX), { a, b }))
end

--- Cria (ou devolve) a conversa entre mim e outro personagem.
---@param me string
---@param myName string
---@param otherCi string
---@param otherName string
---@return integer chatId
local function ensureChat(me, myName, otherCi, otherName)
    local id = findChatId(me, otherCi)
    if id then return id end

    local a, b = orderPair(me, otherCi)
    local aName = a == me and myName or otherName
    local bName = b == me and myName or otherName

    MySQL.query.await(([[
        INSERT INTO %schats (a_citizenid, b_citizenid, a_name, b_name, last_at)
        VALUES (?, ?, ?, ?, NOW())
        ON DUPLICATE KEY UPDATE a_name = VALUES(a_name), b_name = VALUES(b_name)
    ]]):format(PREFIX), { a, b, aName:sub(1, 60), bName:sub(1, 60) })

    return findChatId(me, otherCi)
end

-- ---------------------------------------------------------------- chamadas

---@param call table
---@param reason string
local function endCall(call, reason)
    if not call or call.ended then return end
    call.ended = true
    calls[call.id] = nil
    callByCi[call.caller.citizenid] = nil
    callByCi[call.callee.citizenid] = nil

    local payload = {
        type = 'callEnded',
        callId = call.id,
        chatId = call.chatId,
        reason = reason or 'encerrada',
    }
    for _, person in ipairs({ call.caller, call.callee }) do
        local src = online[person.citizenid]
        if src then
            TriggerClientEvent('srv1_whatsapp:callLeave', src, call.id)
            push(src, payload)
        end
    end
end

---@param citizenid string
---@return table|nil
local function callOf(citizenid)
    local id = callByCi[citizenid]
    return id and calls[id] or nil
end

-- ---------------------------------------------------------------- acoes

local actions = {}

---@param ctx table
function actions.chats(ctx)
    if throttled(ctx.citizenid, 'chats', 400) then return nil, 'calma ai' end
    return listChats(ctx.citizenid)
end

---@param ctx table
function actions.messages(ctx)
    local data = loadMessages(ctx.citizenid, tonumber(ctx.req.chatId), tonumber(ctx.req.before))
    if not data then return nil, 'conversa nao encontrada' end
    return data
end

---@param ctx table
function actions.read(ctx)
    local chat = getChat(tonumber(ctx.req.chatId), ctx.citizenid)
    if not chat then return nil, 'conversa nao encontrada' end

    local affected = MySQL.update.await(([[
        UPDATE %smessages SET read_at = NOW()
        WHERE chat_id = ? AND sender_citizenid <> ? AND read_at IS NULL
    ]]):format(PREFIX), { chat.id, ctx.citizenid })

    if (tonumber(affected) or 0) > 0 then
        pushCi(peerOf(chat, ctx.citizenid).citizenid, { type = 'read', chatId = chat.id })
    end
    return { chatId = chat.id }
end

---@param ctx table
function actions.search(ctx)
    if throttled(ctx.citizenid, 'search', 700) then return nil, 'calma ai' end

    local phone = normalizePhone(ctx.req.phone)
    if not phone then return nil, 'digite o numero com DDD' end

    local row = MySQL.single.await('SELECT citizenid, phone_number, charinfo FROM players WHERE phone_number = ? LIMIT 1', { phone })
    if not row then return nil, 'numero nao encontrado' end
    if row.citizenid == ctx.citizenid then return nil, 'esse numero e o seu' end

    return {
        name = nameFromCharinfo(row.charinfo),
        phone = row.phone_number,
        chatId = findChatId(ctx.citizenid, row.citizenid),
        online = isOnline(row.citizenid),
    }
end

---@param ctx table
function actions.newChat(ctx)
    local phone = normalizePhone(ctx.req.phone)
    if not phone then return nil, 'digite o numero com DDD' end

    local row = MySQL.single.await('SELECT citizenid, phone_number, charinfo FROM players WHERE phone_number = ? LIMIT 1', { phone })
    if not row then return nil, 'numero nao encontrado' end
    if row.citizenid == ctx.citizenid then return nil, 'esse numero e o seu' end

    local chatId = ensureChat(ctx.citizenid, ctx.name, row.citizenid, nameFromCharinfo(row.charinfo))
    if not chatId then return nil, 'nao deu para abrir a conversa' end

    local chat = getChat(chatId, ctx.citizenid)
    if not chat then return nil, 'conversa nao encontrada' end
    return { chat = chatSummary(chat, ctx.citizenid) }
end

---@param ctx table
function actions.send(ctx)
    if throttled(ctx.citizenid, 'send', 700) then return nil, 'calma ai' end

    local chat = getChat(tonumber(ctx.req.chatId), ctx.citizenid)
    if not chat then return nil, 'conversa nao encontrada' end

    local body = cleanText(ctx.req.body, MAX_BODY) or ''
    local image = cleanImageUrl(ctx.req.image)
    if body == '' and not image then return nil, 'escreva algo ou anexe uma foto' end
    if ctx.req.image ~= nil and not image then return nil, 'imagem invalida' end

    local id = MySQL.insert.await(('INSERT INTO %smessages (chat_id, sender_citizenid, body, image_url) VALUES (?, ?, ?, ?)'):format(PREFIX), {
        chat.id, ctx.citizenid, body, image or '',
    })
    if not id then return nil, 'nao deu para enviar' end

    MySQL.update.await(('UPDATE %schats SET last_at = NOW() WHERE id = ?'):format(PREFIX), { chat.id })

    -- nome do autor sempre atualizado no snapshot da conversa
    local mine = chat.a_citizenid == ctx.citizenid and 'a_name' or 'b_name'
    MySQL.update.await(('UPDATE %schats SET %s = ? WHERE id = ?'):format(PREFIX, mine), { ctx.name, chat.id })

    local peer = peerOf(chat, ctx.citizenid)
    local msg = { type = 'message', chatId = chat.id, message = {
        id = id, body = body, image = image or '', at = os.time(), mine = true, seen = false,
    }, chat = chatSummary(chat, ctx.citizenid) }

    -- o destinatario recebe a conversa pelo ponto de vista dele
    local chatForPeer = {
        id = chat.id,
        a_citizenid = chat.a_citizenid,
        b_citizenid = chat.b_citizenid,
        a_name = chat.a_name,
        b_name = chat.b_name,
        at = os.time(),
    }
    pushCi(peer.citizenid, {
        type = 'message',
        chatId = chat.id,
        message = { id = id, body = body, image = image or '', at = os.time(), mine = false, seen = false },
        chat = chatSummary(chatForPeer, peer.citizenid),
    })

    return { message = msg.message, chat = chatSummary(chat, ctx.citizenid) }
end

---@param ctx table
function actions.call(ctx)
    if throttled(ctx.citizenid, 'call', 3000) then return nil, 'calma ai' end

    local chat = getChat(tonumber(ctx.req.chatId), ctx.citizenid)
    if not chat then return nil, 'conversa nao encontrada' end

    local peer = peerOf(chat, ctx.citizenid)
    local peerSrc = online[peer.citizenid]
    if not peerSrc then return nil, 'o contato esta offline' end
    if callOf(ctx.citizenid) then return nil, 'voce ja esta em uma chamada' end
    if callOf(peer.citizenid) then return nil, 'o contato esta em outra chamada' end

    callSeq = callSeq + 1
    local id = ('c%d-%d'):format(GetGameTimer(), callSeq)
    local call = {
        id = id,
        chatId = chat.id,
        channel = CHANNEL_BASE + (callSeq % 50000),
        state = 'ringing',
        caller = { citizenid = ctx.citizenid, source = ctx.source, name = ctx.name },
        callee = { citizenid = peer.citizenid, source = peerSrc, name = peer.name },
    }
    calls[id] = call
    callByCi[ctx.citizenid] = id
    callByCi[peer.citizenid] = id

    push(ctx.source, { type = 'calling', callId = id, chatId = chat.id, peer = peer.name })
    push(peerSrc, { type = 'incomingCall', callId = id, chatId = chat.id, from = ctx.name })

    SetTimeout(RING_MS, function()
        if calls[id] and calls[id].state == 'ringing' then endCall(call, 'sem resposta') end
    end)

    return { callId = id, state = 'ringing', peer = peer.name }
end

---@param ctx table
function actions.callAccept(ctx)
    local call = calls[tostring(ctx.req.callId or '')]
    if not call or call.state ~= 'ringing' then return nil, 'essa chamada nao existe mais' end
    if call.callee.citizenid ~= ctx.citizenid then return nil, 'essa chamada nao e sua' end

    local srcCaller = online[call.caller.citizenid]
    local srcCallee = online[call.callee.citizenid]
    if not srcCaller or not srcCallee then
        endCall(call, 'contato saiu')
        return nil, 'conexao perdida'
    end

    call.state = 'active'
    call.startedAt = os.time()

    TriggerClientEvent('srv1_whatsapp:callJoin', srcCaller, call.id, call.channel)
    TriggerClientEvent('srv1_whatsapp:callJoin', srcCallee, call.id, call.channel)

    local active = { type = 'callActive', callId = call.id, chatId = call.chatId, channel = call.channel, at = call.startedAt }
    push(srcCaller, active)
    push(srcCallee, active)

    return { callId = call.id, state = 'active', channel = call.channel, at = call.startedAt }
end

---@param ctx table
function actions.callReject(ctx)
    local call = calls[tostring(ctx.req.callId or '')]
    if not call then return nil, 'essa chamada nao existe mais' end
    if call.callee.citizenid ~= ctx.citizenid then return nil, 'essa chamada nao e sua' end
    endCall(call, 'recusada')
    return { callId = call.id }
end

---@param ctx table
function actions.callEnd(ctx)
    local call = calls[tostring(ctx.req.callId or '')]
    if not call then return { callId = tostring(ctx.req.callId or '') } end
    if call.caller.citizenid ~= ctx.citizenid and call.callee.citizenid ~= ctx.citizenid then
        return nil, 'essa chamada nao e sua'
    end
    endCall(call, 'encerrada')
    return { callId = call.id }
end

-- ---------------------------------------------------------------- evento

---@param source number
---@param req table
local function respond(source, req, ok, payload)
    TriggerClientEvent('srv1_whatsapp:res', source, req and req.id or '?', ok, payload)
end

RegisterNetEvent('srv1_whatsapp:req', function(req)
    local source = source
    if type(req) ~= 'table' then return end
    if type(req.id) ~= 'string' or #req.id > 64 then return end

    local player = getPlayer(source)
    if not player then return respond(source, req, false, 'personagem nao carregado') end

    local citizenid, name = identity(player)
    if not citizenid then return respond(source, req, false, 'sem identidade') end

    -- foto: assincrona (screenshot-basic -> Fivemanage)
    if req.action == 'photo' then
        if throttled(citizenid, 'photo', 5000) then
            return respond(source, req, false, 'espere para tirar outra foto')
        end
        captureAndUpload(source, function(url, err)
            if not url then return respond(source, req, false, err or 'nao deu para tirar a foto') end
            respond(source, req, true, { url = url })
        end)
        return
    end

    local handler = actions[req.action or '']
    if not handler then return respond(source, req, false, 'acao desconhecida') end

    local ok, payload, err = pcall(handler, {
        source = source,
        citizenid = citizenid,
        name = name,
        req = req,
    })

    if not ok then
        print(('[srv1_whatsapp] erro em %s: %s'):format(tostring(req.action), tostring(payload)))
        return respond(source, req, false, 'erro interno')
    end

    if payload == nil then return respond(source, req, false, err or 'nao deu') end
    respond(source, req, true, payload)
end)

-- ---------------------------------------------------------------- presenca

---@param ci string
---@param isOn boolean
local function announcePresence(ci, isOn)
    local rows = MySQL.query.await(([[
        SELECT id, a_citizenid, b_citizenid FROM %schats
        WHERE a_citizenid = ? OR b_citizenid = ?
    ]]):format(PREFIX), { ci, ci }) or {}

    for _, row in ipairs(rows) do
        local other = row.a_citizenid == ci and row.b_citizenid or row.a_citizenid
        pushCi(other, { type = 'presence', chatId = row.id, online = isOn })
    end
end

RegisterNetEvent('QBCore:Server:PlayerLoaded', function(player)
    local data = player and player.PlayerData
    if not data or not data.citizenid then return end
    online[data.citizenid] = data.source
    bySource[data.source] = data.citizenid
    SetTimeout(1500, function()
        if online[data.citizenid] then announcePresence(data.citizenid, true) end
    end)
end)

RegisterNetEvent('QBCore:Server:OnPlayerUnload', function(source)
    local ci = bySource[source]
    if not ci then return end
    online[ci] = nil
    bySource[source] = nil

    local call = callOf(ci)
    if call then endCall(call, 'contato saiu') end
    announcePresence(ci, false)
end)

AddEventHandler('playerDropped', function()
    local src = source
    local ci = bySource[src]
    if not ci then return end
    online[ci] = nil
    bySource[src] = nil

    local call = callOf(ci)
    if call then endCall(call, 'contato saiu') end
    announcePresence(ci, false)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, call in pairs(calls) do
        for _, person in ipairs({ call.caller, call.callee }) do
            local src = online[person.citizenid]
            if src then TriggerClientEvent('srv1_whatsapp:callLeave', src, call.id) end
        end
    end
    calls = {}
    callByCi = {}
end)

-- ---------------------------------------------------------------- banco

CreateThread(function()
    local ok, err = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS %schats (
              id INT UNSIGNED NOT NULL AUTO_INCREMENT,
              a_citizenid VARCHAR(64) NOT NULL,
              b_citizenid VARCHAR(64) NOT NULL,
              a_name VARCHAR(60) NOT NULL,
              b_name VARCHAR(60) NOT NULL,
              created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              last_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (id),
              UNIQUE KEY uq_pair (a_citizenid, b_citizenid),
              KEY idx_a (a_citizenid),
              KEY idx_b (b_citizenid),
              KEY idx_last (last_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ]]):format(PREFIX))

        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS %smessages (
              id INT UNSIGNED NOT NULL AUTO_INCREMENT,
              chat_id INT UNSIGNED NOT NULL,
              sender_citizenid VARCHAR(64) NOT NULL,
              body VARCHAR(1000) NOT NULL DEFAULT '',
              image_url VARCHAR(512) NOT NULL DEFAULT '',
              read_at TIMESTAMP NULL DEFAULT NULL,
              created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (id),
              KEY idx_chat (chat_id, id),
              KEY idx_unread (chat_id, read_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ]]):format(PREFIX))
    end)

    if ok then
        print('[srv1_whatsapp] tabelas ok (srv1_wa_chats/messages)')
    else
        print('[srv1_whatsapp] ERRO ao criar tabelas: ' .. tostring(err))
    end

    -- quem ja estava online quando o resource subiu
    SetTimeout(2000, function()
        for _, src in ipairs(GetPlayers()) do
            local player = getPlayer(tonumber(src))
            if player and player.PlayerData and player.PlayerData.citizenid then
                online[player.PlayerData.citizenid] = tonumber(src)
                bySource[tonumber(src)] = player.PlayerData.citizenid
            end
        end
    end)
end)
