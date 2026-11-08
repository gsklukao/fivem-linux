# F4j2 — Instagram do servidor (app interno do npwd)

- Data: 2026-11-07
- Resource novo: `resources/local/srv1_instagram` (server-only)
- NUI + ponte: patch `patches/npwd-f4j3-instagram.patch`

Não é integração com o Instagram de verdade. É uma rede social **do servidor**:
posts, curtidas, comentários e perfil ficam nas tabelas `srv1_ig_*` do MySQL e
valem só para quem está jogando aqui.

## 1. Arquitetura

```
NUI do app (dentro do npwd, cfx-nui-npwd)
  dist/html/srv1-instagram.js
        │  fetch('https://npwd/srv1Instagram', {action, ...})
        ▼
ponte no client do npwd
  dist/game/client/srv1_instagram.lua
        │  TriggerServerEvent('srv1_instagram:req', req)
        ▼
servidor
  resources/local/srv1_instagram/server/main.lua
        │  TriggerClientEvent('srv1_instagram:res', src, id, ok, payload)
        ▼
NUI (cb do NUI callback resolve o fetch)
```

Por que a ponte fica dentro do npwd: o NUI callback (`fetch('https://npwd/...')`)
é resolvido pelo resource dono da página. O app roda dentro do npwd, então a
ponte tem que estar lá. A regra de negócio (identidade, limites, SQL, upload)
fica toda no `srv1_instagram`, que é um resource normal.

O tile na home é uma entrada **na lista de apps do npwd** (`id: "INSTAGRAM"`,
`path: "/instagram"`), adicionada pelo patch do bundle. O logo (gradiente +
câmera) é pintado pelo `srv1-instagram.js`, porque o icon set do npwd não tem
Instagram. O app só aparece quando o router do npwd está em `#/instagram`; o
botão voltar do celular fecha o app sozinho.

## 2. Banco

`import.sql`/`sql/install.sql` (idempotente; o `server/main.lua` também cria no
start):

| Tabela | Colunas |
|---|---|
| `srv1_ig_posts` | `id`, `citizenid`, `author_name`, `content`, `image_url`, `deleted`, `created_at` |
| `srv1_ig_likes` | `post_id`, `citizenid`, `created_at` (PK composta: 1 curtida por pessoa) |
| `srv1_ig_comments` | `id`, `post_id`, `citizenid`, `author_name`, `content`, `created_at` |

`deleted` é soft delete (o post some do feed, o histórico fica no banco).

## 3. Protocolo (ações)

| Ação | Envia | Devolve |
|---|---|---|
| `feed` | `before?` (id do último post) | `{posts[], hasMore}` |
| `post` | `content`, `image?` | feed atualizado |
| `like` | `postId` | `{postId, liked, likes}` |
| `comment` | `postId`, `content` | post + comentários |
| `comments` | `postId` | `{post, items[]}` |
| `delete` | `postId` | feed atualizado |
| `profile` | — | `{name, stats{posts,likes,comments}, items[]}` |

Resposta sempre `{ok: true, data}` ou `{ok: false, data: "mensagem"}`. A ponte
tem timeout de 25 s para o servidor não deixar a tela presa.

## 4. Foto

A foto **não** passa pelo resource: a NUI usa a câmera e a galeria do próprio
npwd pela ponte `window.srv1.photo` (`dist/html/srv1-fit.js`), que chama os
canais NUI que o npwd já registra:

- `photo.take()` → `npwd:TakePhoto` — fecha o celular, esconde HUD/radar, tira
  o print, sobe no Fivemanage e grava em `npwd_phone_gallery`; devolve
  `{ id, image }`.
- `photo.list()` → `npwd:FetchPhotos` — lista as fotos do personagem (a mesma
  galeria do app Câmera).

O `post` recebe só a URL (`image`), validada contra
`https://r2.fivemanage.com/` e `https://i.fivemanage.com/`. O resource não
depende mais de `screenshot-basic` nem de `SCREENSHOT_BASIC_TOKEN`; não existe
mais a ação `photo` no servidor.

A ponte e o botão **Galeria** vêm do patch
`patches/npwd-f4j5-apps-foto-e-digitacao.patch`.

## 5. Como testar no jogo

1. `F1` → tile **Instagram** (último da grade).
2. `+` → escrever, opcionalmente **Tirar foto**, **Publicar**.
3. Curtir (coração), comentar (balão), perfil (ícone de pessoa) → apagar post
   próprio (lixeira).
4. Segundo personagem: precisa aparecer o post do primeiro com a curtida
   refletida.

Sem jogador online, o teste mínimo é o start:

```
[srv1_instagram] tabelas ok (srv1_ig_posts/likes/comments)
[SELFTEST] OK banco: tabela srv1_ig_posts (instagram)
```

## 6. Roadmap (não implementado)

- seguir/deixar de seguir e feed filtrado;
- notificação de curtida/comentário (usar o sistema de notificação do npwd);
- stories com expiração;
- moderação (admin apagar post de terceiro);
- limite de posts por dia por personagem (hoje é só throttle de 15 s).
