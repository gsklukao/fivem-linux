-- srv1_instagram — Instagram local do srv1.
--
-- App interno do celular (npwd): feed, post com foto, curtida, comentario e
-- perfil. Nada de rede social externa: tudo fica nas tabelas srv1_ig_* deste
-- banco. A foto NAO e tirada aqui: a NUI chama a camera do proprio npwd
-- (npwd:UploadPhoto), que ja esconde o HUD, sobe no Fivemanage e grava na
-- galeria do personagem (npwd_phone_gallery).
--
-- O NUI do app roda dentro do npwd (dist/html/srv1-instagram.js) e conversa
-- com este servidor pelo bridge em dist/game/client/srv1_instagram.lua:
--
--   NUI --fetch('https://npwd/srv1Instagram')--> bridge (npwd)
--        --TriggerServerEvent('srv1_instagram:req')--> aqui
--        <--TriggerClientEvent('srv1_instagram:res')--
--
-- Regra do projeto: valida TUDO aqui. O cliente so manda intencao (texto,
-- postId); identidade, autoria, limites e URL da imagem sao decididos no
-- servidor. Nunca devolvemos citizenid de outro jogador para a NUI.

local PREFIX = 'srv1_ig_'
local MAX_CONTENT = 280
local MAX_COMMENT = 200
local FEED_LIMIT = 20

-- upload aceito em post: a camera do npwd sobe no Fivemanage
local IMAGE_PREFIXES = {
    'https://r2.fivemanage.com/',
    'https://i.fivemanage.com/',
}

local lastAction = {} -- [citizenid] = { post = ms, comment = ms, like = ms, feed = ms }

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

-- ---------------------------------------------------------------- consultas

---@param citizenid string
---@param before integer|nil
---@return table
local function loadFeed(citizenid, before)
    local where = 'p.deleted = 0'
    local params = { citizenid, citizenid }

    if type(before) == 'number' and before > 0 then
        where = where .. ' AND p.id < ?'
        params[#params + 1] = math.floor(before)
    end
    params[#params + 1] = FEED_LIMIT + 1

    local sql = ([[
        SELECT p.id, p.author_name AS author, p.content, p.image_url AS image,
               UNIX_TIMESTAMP(p.created_at) AS at,
               (SELECT COUNT(*) FROM %slikes l WHERE l.post_id = p.id) AS likes,
               (SELECT COUNT(*) FROM %scomments c WHERE c.post_id = p.id) AS comments,
               EXISTS(SELECT 1 FROM %slikes l2 WHERE l2.post_id = p.id AND l2.citizenid = ?) AS liked,
               (p.citizenid = ?) AS mine
        FROM %sposts p
        WHERE %s
        ORDER BY p.id DESC
        LIMIT ?
    ]]):format(PREFIX, PREFIX, PREFIX, PREFIX, where)

    local rows = MySQL.query.await(sql, params) or {}
    local hasMore = #rows > FEED_LIMIT
    if hasMore then rows[FEED_LIMIT + 1] = nil end

    local posts = {}
    for i = 1, #rows do
        local row = rows[i]
        posts[i] = {
            id = row.id,
            author = row.author,
            content = row.content,
            image = row.image,
            at = row.at,
            likes = row.likes,
            comments = row.comments,
            liked = truthy(row.liked),
            mine = truthy(row.mine),
        }
    end
    return { posts = posts, hasMore = hasMore }
end

---@param citizenid string
---@param name string
---@return table
local function loadProfile(citizenid, name)
    local stats = MySQL.single.await(([[
        SELECT
          (SELECT COUNT(*) FROM %sposts WHERE citizenid = ? AND deleted = 0) AS posts,
          (SELECT COUNT(*) FROM %slikes l JOIN %sposts p ON p.id = l.post_id
             WHERE p.citizenid = ? AND p.deleted = 0) AS likes,
          (SELECT COUNT(*) FROM %scomments c JOIN %sposts p ON p.id = c.post_id
             WHERE p.citizenid = ? AND p.deleted = 0) AS comments
    ]]):format(PREFIX, PREFIX, PREFIX, PREFIX, PREFIX), { citizenid, citizenid, citizenid }) or {}

    local rows = MySQL.query.await(([[
        SELECT p.id, p.content, p.image_url AS image, UNIX_TIMESTAMP(p.created_at) AS at,
               (SELECT COUNT(*) FROM %slikes l WHERE l.post_id = p.id) AS likes,
               (SELECT COUNT(*) FROM %scomments c WHERE c.post_id = p.id) AS comments
        FROM %sposts p
        WHERE p.citizenid = ? AND p.deleted = 0
        ORDER BY p.id DESC
        LIMIT 30
    ]]):format(PREFIX, PREFIX, PREFIX), { citizenid }) or {}

    local items = {}
    for i = 1, #rows do
        local row = rows[i]
        items[i] = {
            id = row.id,
            content = row.content,
            image = row.image,
            at = row.at,
            likes = row.likes,
            comments = row.comments,
            mine = true,
        }
    end

    return {
        name = name,
        stats = {
            posts = stats.posts or 0,
            likes = stats.likes or 0,
            comments = stats.comments or 0,
        },
        items = items,
    }
end

---@param postId integer
---@return table|nil
local function loadPost(postId)
    return MySQL.single.await(('SELECT id, author_name AS author, content FROM %sposts WHERE id = ? AND deleted = 0'):format(PREFIX), { postId })
end

-- ---------------------------------------------------------------- acoes

local actions = {}

---@param ctx table
function actions.feed(ctx)
    if throttled(ctx.citizenid, 'feed', 400) then return nil, 'calma ai' end
    return loadFeed(ctx.citizenid, ctx.req.before)
end

---@param ctx table
function actions.post(ctx)
    if throttled(ctx.citizenid, 'post', 15000) then return nil, 'espere alguns segundos para postar de novo' end

    local content = cleanText(ctx.req.content, MAX_CONTENT) or ''
    local image = cleanImageUrl(ctx.req.image)

    if content == '' and not image then
        return nil, 'escreva algo ou tire uma foto'
    end
    if ctx.req.image ~= nil and not image then
        return nil, 'imagem invalida'
    end

    MySQL.insert.await(('INSERT INTO %sposts (citizenid, author_name, content, image_url) VALUES (?, ?, ?, ?)'):format(PREFIX), {
        ctx.citizenid, ctx.name, content, image or '',
    })

    return loadFeed(ctx.citizenid, nil)
end

---@param ctx table
function actions.like(ctx)
    if throttled(ctx.citizenid, 'like', 300) then return nil, 'calma ai' end

    local postId = tonumber(ctx.req.postId)
    if not postId then return nil, 'post invalido' end
    if not loadPost(postId) then return nil, 'post nao existe mais' end

    local liked = tonumber(MySQL.scalar.await(('SELECT COUNT(*) FROM %slikes WHERE post_id = ? AND citizenid = ?'):format(PREFIX), { postId, ctx.citizenid })) or 0
    if liked > 0 then
        MySQL.update.await(('DELETE FROM %slikes WHERE post_id = ? AND citizenid = ?'):format(PREFIX), { postId, ctx.citizenid })
    else
        MySQL.insert.await(('INSERT IGNORE INTO %slikes (post_id, citizenid) VALUES (?, ?)'):format(PREFIX), { postId, ctx.citizenid })
    end

    return {
        postId = postId,
        liked = liked == 0,
        likes = tonumber(MySQL.scalar.await(('SELECT COUNT(*) FROM %slikes WHERE post_id = ?'):format(PREFIX), { postId })) or 0,
    }
end

---@param ctx table
function actions.comment(ctx)
    if throttled(ctx.citizenid, 'comment', 2000) then return nil, 'espere um pouco para comentar de novo' end

    local postId = tonumber(ctx.req.postId)
    local content = cleanText(ctx.req.content, MAX_COMMENT)
    if not postId then return nil, 'post invalido' end
    if not content then return nil, ('comentario vazio ou acima de %d caracteres'):format(MAX_COMMENT) end
    if not loadPost(postId) then return nil, 'post nao existe mais' end

    MySQL.insert.await(('INSERT INTO %scomments (post_id, citizenid, author_name, content) VALUES (?, ?, ?, ?)'):format(PREFIX), {
        postId, ctx.citizenid, ctx.name, content,
    })

    return actions.comments({ citizenid = ctx.citizenid, req = { postId = postId } })
end

---@param ctx table
function actions.comments(ctx)
    local postId = tonumber(ctx.req.postId)
    if not postId then return nil, 'post invalido' end

    local post = loadPost(postId)
    if not post then return nil, 'post nao existe mais' end

    local rows = MySQL.query.await(([[
        SELECT id, author_name AS author, content, UNIX_TIMESTAMP(created_at) AS at, (citizenid = ?) AS mine
        FROM %scomments WHERE post_id = ? ORDER BY id ASC LIMIT 100
    ]]):format(PREFIX), { ctx.citizenid, postId }) or {}

    local items = {}
    for i = 1, #rows do
        local row = rows[i]
        items[i] = {
            id = row.id,
            author = row.author,
            content = row.content,
            at = row.at,
            mine = truthy(row.mine),
        }
    end

    return { post = { id = post.id, author = post.author, content = post.content }, items = items }
end

---@param ctx table
actions['delete'] = function(ctx)
    local postId = tonumber(ctx.req.postId)
    if not postId then return nil, 'post invalido' end

    local owner = MySQL.scalar.await(('SELECT citizenid FROM %sposts WHERE id = ? AND deleted = 0'):format(PREFIX), { postId })
    if not owner then return nil, 'post nao existe mais' end
    if owner ~= ctx.citizenid then return nil, 'esse post nao e seu' end

    MySQL.update.await(('UPDATE %sposts SET deleted = 1 WHERE id = ?'):format(PREFIX), { postId })
    return loadFeed(ctx.citizenid, nil)
end

---@param ctx table
function actions.profile(ctx)
    return loadProfile(ctx.citizenid, ctx.name)
end

-- ---------------------------------------------------------------- evento

---@param req table
local function respond(source, req, ok, payload)
    TriggerClientEvent('srv1_instagram:res', source, req and req.id or '?', ok, payload)
end

RegisterNetEvent('srv1_instagram:req', function(req)
    local source = source
    if type(req) ~= 'table' then return end
    if type(req.id) ~= 'string' or #req.id > 64 then return end

    local player = getPlayer(source)
    if not player then return respond(source, req, false, 'personagem nao carregado') end

    local citizenid, name = identity(player)
    if not citizenid then return respond(source, req, false, 'sem identidade') end

    -- foto: quem tira e sobe e a camera do npwd (npwd:UploadPhoto), chamada
    -- direto pela NUI. Aqui so validamos a URL recebida no post.
    local handler = actions[req.action or '']
    if not handler then return respond(source, req, false, 'acao desconhecida') end

    local ok, payload, err = pcall(handler, {
        source = source,
        citizenid = citizenid,
        name = name,
        req = req,
    })

    if not ok then
        print(('[srv1_instagram] erro em %s: %s'):format(tostring(req.action), tostring(payload)))
        return respond(source, req, false, 'erro interno')
    end

    if payload == nil then return respond(source, req, false, err or 'nao deu') end
    respond(source, req, true, payload)
end)

--- Prepara o banco na primeira vez que o resource sobe (idempotente).
CreateThread(function()
    local ok, err = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS %sposts (
              id INT UNSIGNED NOT NULL AUTO_INCREMENT,
              citizenid VARCHAR(64) NOT NULL,
              author_name VARCHAR(60) NOT NULL,
              content VARCHAR(300) NOT NULL DEFAULT '',
              image_url VARCHAR(512) NOT NULL DEFAULT '',
              deleted TINYINT(1) NOT NULL DEFAULT 0,
              created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (id),
              KEY idx_author (citizenid),
              KEY idx_created (created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ]]):format(PREFIX))

        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS %slikes (
              post_id INT UNSIGNED NOT NULL,
              citizenid VARCHAR(64) NOT NULL,
              created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (post_id, citizenid)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ]]):format(PREFIX))

        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS %scomments (
              id INT UNSIGNED NOT NULL AUTO_INCREMENT,
              post_id INT UNSIGNED NOT NULL,
              citizenid VARCHAR(64) NOT NULL,
              author_name VARCHAR(60) NOT NULL,
              content VARCHAR(300) NOT NULL,
              created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (id),
              KEY idx_post (post_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ]]):format(PREFIX))
    end)

    if ok then
        print('[srv1_instagram] tabelas ok (srv1_ig_posts/likes/comments)')
    else
        print('[srv1_instagram] ERRO ao criar tabelas: ' .. tostring(err))
    end
end)
