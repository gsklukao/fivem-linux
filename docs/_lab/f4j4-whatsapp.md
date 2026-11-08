# F4j4 — WhatsApp do servidor (app interno do npwd)

- Data: 2026-11-07
- Resource: `resources/local/srv1_whatsapp` (server-only)
- NUI + ponte: `patches/npwd-f4j4-whatsapp.patch`
- Foto/galeria: `patches/npwd-f4j5-apps-foto-e-digitacao.patch` (câmera do npwd)

Rede de mensagens **do servidor**: conversas 1:1, texto, foto, confirmação de
leitura e **chamada de voz** pelo canal do `pma-voice` (o mesmo motor que o app
de telefone do npwd usa). Nada é enviado para WhatsApp/Meta ou qualquer
serviço externo; a única requisição de rede é o upload da foto, no Fivemanage
(mesmo caminho da câmera do celular).

## 1. Arquitetura

```
NUI do app (dentro do npwd, cfx-nui-npwd)
  dist/html/srv1-whatsapp.js
        │  fetch('https://npwd/srv1Whatsapp', {action, ...})
        ▼
ponte no client do npwd
  dist/game/client/srv1_whatsapp.lua
        │  TriggerServerEvent('srv1_whatsapp:req', req)
        ▼
servidor
  resources/local/srv1_whatsapp/server/main.lua
        │  TriggerClientEvent('srv1_whatsapp:res', src, id, ok, payload)
        │  TriggerClientEvent('srv1_whatsapp:push', src, evento)   (mensagem, presença, chamada)
        ▼
NUI (resolve o fetch / atualiza a tela)
```

A ponte precisa ficar dentro do npwd porque o NUI callback
(`fetch('https://npwd/...')`) é resolvido pelo resource dono da página.

Chamada de voz:

```
servidor escolhe o canal (100000 + n)
   → TriggerClientEvent('srv1_whatsapp:callJoin', src, callId, canal)
   → client: exports['pma-voice'].setCallChannel(canal)
   → pma-voice:setPlayerCall (servidor do pma-voice) coloca os dois no canal
   → fim da chamada: setCallChannel(0)
```

O `pma-voice` já é dependência do npwd; `setr voice_enableCalls 1` está no
`server.cfg` e no template (o padrão do pma-voice já é 1, o convar é para não
depender de default).

## 2. Banco

`sql/install.sql` (idempotente; o `server/main.lua` também cria no start):

| Tabela | Colunas |
|---|---|
| `srv1_wa_chats` | `id`, `a_citizenid`, `b_citizenid`, `a_name`, `b_name`, `created_at`, `last_at` |
| `srv1_wa_messages` | `id`, `chat_id`, `sender_citizenid`, `body`, `image_url`, `read_at`, `created_at` |

- o par de personagens é ordenado (`a_citizenid < b_citizenid`) com
  `UNIQUE (a_citizenid, b_citizenid)` → **uma** conversa por par;
- `a_name`/`b_name` são o nome exibido (snapshot; atualizado a cada envio);
- `read_at` nulo = mensagem ainda não lida pelo destinatário (os dois "✅" na
  tela).

## 3. Protocolo

| Ação | Envia | Devolve |
|---|---|---|
| `chats` | — | `{chats[]}` (nome, telefone, última mensagem, não lidas, online) |
| `messages` | `chatId`, `before?` | `{chat, messages[], hasMore}` |
| `send` | `chatId`, `body`, `image?` | `{message, chat}` |
| `read` | `chatId` | `{chatId}` (e avisa o autor) |
| `search` | `phone` | `{name, phone, chatId?, online}` |
| `newChat` | `phone` | `{chat}` |
| `call` | `chatId` | `{callId, state, peer}` |
| `callAccept` | `callId` | `{callId, state, channel, at}` |
| `callReject` | `callId` | `{callId}` |
| `callEnd` | `callId` | `{callId}` |
| `callMute` | `muted`, `channel` | **local**, sem servidor: `setCallChannel(0/canal)` |

Push do servidor (`srv1_whatsapp:push` → `SendNUIMessage`):

| `type` | Quando | Conteúdo |
|---|---|---|
| `message` | mensagem nova | `{chatId, message, chat}` (chat no ponto de vista do destinatário) |
| `read` | destinatário leu | `{chatId}` |
| `presence` | contato entrou/saiu | `{chatId, online}` |
| `calling` | chamada saindo | `{callId, chatId, peer}` |
| `incomingCall` | chamada chegando | `{callId, chatId, from}` |
| `callActive` | atendida | `{callId, chatId, channel, at}` |
| `callEnded` | fim/recusa/tempo | `{callId, chatId, reason}` |

## 4. Regras de segurança

- identidade, autoria e nomes vêm do `qbx_core` no servidor; o cliente só manda
  intenção (`chatId`, `body`, `image`, `phone`);
- `citizenid` de outro jogador **nunca** vai para a NUI (só nome, telefone e
  flags `mine`/`seen`/`online`);
- acesso à conversa é conferido no servidor (`WHERE ... AND (a = ? OR b = ?)`);
- busca por número é exata em `players.phone_number` e recusa o próprio número;
- limites: 900 caracteres por mensagem;
- throttle por personagem: envio 0,7 s, busca 0,7 s, chats 0,4 s, chamada 3 s;
- foto só é aceita se a URL começar com `https://r2.fivemanage.com/` ou
  `https://i.fivemanage.com/` (o upload é feito pela câmera do npwd, não pelo
  resource);
- texto renderizado com `textContent` (sem `innerHTML`);
- chamada: só entre dois personagens online, um por vez, canal decidido no
  servidor e liberado no fim (inclusive em queda/desconexão).

## 5. Interface

- tile verde com logo do WhatsApp no grid do npwd (`#/whatsapp`);
- **Conversas**: avatar, nome, prévia, hora, não lidas, online e tique azul;
- **conversa**: bolhas (verde para mim), foto, hora, ✅/✅✅, botão de chamada;
- **Nova**: digita o número → procura em `players` → "Conversar";
- **chamada**: tela cheia com atendida/recusada/ativa, cronômetro, mudo e
  desligar; se o celular estiver fechado, o aviso aparece no topo da tela
  ("Abra o celular (F1) e toque em atender");
- som: beep de mensagem e toque de chamada (WebAudio; se o NUI bloquear áudio,
  a tela continua funcionando).

## 6. Como testar (2 personagens)

1. Os dois entram e abrem o celular (`F1`) → tile **WhatsApp**.
2. A abre **Nova**, digita o número do B (só dígitos) → **Conversar**.
3. A envia texto; B deve ver a mensagem, o badge e o aviso no topo.
4. B abre a conversa → o tique de A fica azul (✅✅).
5. **Câmera** no composer → a câmera do npwd abre (fecha o celular, esconde
   HUD/radar) → foto anexada → enviar. **Galeria** lista as fotos já tiradas.
6. **Telefone** no topo da conversa → B recebe a chamada → atender → falar
   (voz do jogo, canal do pma-voice); mudo/desligar.
7. Fechar o celular durante a chamada: a voz continua; reabrir (`F1`) volta na
   tela da chamada.

Sem jogador online, o teste mínimo é o start:

```
[srv1_whatsapp] tabelas ok (srv1_wa_chats/messages)
[SELFTEST] OK banco: tabela srv1_wa_chats (whatsapp)
```

## 7. Limitações e roadmap

- **Vídeo** não existe: o FiveM não expõe webcam nem stream de mídia para a
  NUI, e o `screenshot-basic` só devolve JPEG de tela cheia. "Chamada de vídeo"
  ficaria em ~1 fps e pesada; ficou de fora por decisão de escopo.
- grupos, mensagens de voz (áudio) e status/stories não estão implementados;
- histórico de chamadas não é persistido (só a chamada em andamento);
- mídia enviada fica no Fivemanage (externa). Para 100% local, trocar o upload
  por armazenamento no próprio servidor e servir por `https://cfx-nui-...`.
