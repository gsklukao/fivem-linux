# F4j3 — auditoria do celular (o que é necessário e o que faz request pra fora)

- Data: 2026-11-07
- Resource: `npwd` + dependências + `srv1_instagram`
- Objetivo: saber o que o celular realmente precisa, o que sai para a
  internet e o que pode ser removido.

## 1. Cadeia de resources do celular

| Resource | Necessário? | Para quê | Fala com a internet? |
|---|---|---|---|
| `npwd` | sim | o celular | só o upload de foto (server) |
| `screenshot-basic` | sim | captura de tela da câmera do npwd (o Instagram/WhatsApp usam essa câmera) | não (grava em `.tmp` local) |
| `pma-voice` | sim | chamadas de voz do npwd (`dependency` no fxmanifest) | não (voz do jogo) |
| `oxmysql` | sim | banco (`npwd_*`, `srv1_ig_*`) | MySQL em `127.0.0.1` |
| `qbx_core` | sim | identidade (`citizenid`, `charinfo`) | não |
| `srv1_instagram` | novo | feed/post/curtida/comentário local | não (foto pela câmera do npwd) |
| `srv1_whatsapp` | novo | conversas 1:1, texto/foto, leitura e chamada de voz | não (foto pela câmera do npwd) |

Não existe outro resource de celular (`qbx_phone`, `np_phone`…): a busca por
`*phone*`/`*npwd*` em `resources/` devolve só o `npwd`.

`srv1_hud` não faz parte do celular (HUD/bússola) e não tem request externo.

## 2. O que saía para fora (e o que foi feito)

| Origem | Destino | Necessário? | Decisão |
|---|---|---|---|
| App **Browser** do npwd | qualquer site (iframe) | **não** | removido do bundle (`patches/npwd-f4j3-instagram.patch`). Era o único item que abria a internet inteira dentro do celular |
| Upload de foto (`images.url`) | `api.fivemanage.com` → devolve `r2.fivemanage.com` | sim | mantido: é o único backend de foto do npwd (token em `secrets.cfg`) |
| Sprite de emoji | `unpkg.com/emoji-datasource-*` | não | `twitter.enableEmojis=false`. O seletor de emoji do app Twitter baixava um atlas de PNG de 1 MB do unpkg |
| Métricas/Sentry | — | não | `debug.sentryEnabled=false` (já era) e `debug.enabled=false` agora |
| Webhook de Twitter (`TWITTER_WEBHOOK`) | Discord | não | convar vazia: nenhum request |
| Mensagem de voz (`voiceMessage.url`) | Fivemanage áudio | não (desligado) | `voiceMessage.enabled=false`; a URL do bundle tem typo (`api.fivemange`) — corrigir quando ligar |
| `imageSafety.safeImageUrls` | — | — | é **whitelist de exibição**, não faz download no servidor. `filterUnsafeImageUrls=true`, `embedUnsafeImages=false` |

Sobrou **um** destino externo, só quando o jogador tira/usa foto:
`api.fivemanage.com` (upload) e `r2.fivemanage.com` (exibição da imagem).

### Por que não coloquei CSP bloqueando o resto

A NUI roda em `https://cfx-nui-npwd`. Um `Content-Security-Policy` com
`connect-src 'self'` quebra o próprio callback do NUI
(`fetch('https://npwd/...')`, host diferente da origem) e `style-src` sem
`'unsafe-inline'` quebra o MUI inteiro. O ganho seria bloquear o atlas de emoji
— que já está desligado no config. Não vale o risco de quebrar o celular.

## 3. Apps que sobraram no celular

Todos locais (banco do servidor), nenhum abre rede:

| App | Observação |
|---|---|
| Telefone, Mensagens, Contatos | núcleo do RP |
| Darkchat, Twitter (X), Match, Marketplace, Notas, Calculadora, Ajustes, Câmera | usam `npwd_*` no MySQL |
| **Instagram** (novo) | `srv1_ig_*` no MySQL |
| **WhatsApp** (novo) | `srv1_wa_*` no MySQL + chamada de voz pelo `pma-voice` |

Remover mais apps é decisão de design, não de segurança. Se quiser enxugar,
os candidatos naturais são `match`, `darkchat` e `marketplace` — mas sair do
grid exige mais uma edição na lista `Lle` do bundle.

## 4. Segurança do app novo (`srv1_instagram`)

- identidade e autoria vêm de `qbx_core` no servidor; o cliente só manda
  intenção (`content`, `postId`) e **nunca** escolhe autor;
- `citizenid` de outro jogador não é enviado para a NUI (só `author_name` e um
  flag `mine`);
- limites: 280 caracteres no post, 200 no comentário, 4 MB na foto;
- throttle por personagem: post 15 s, comentário 2 s, curtida 0,3 s,
  foto 5 s, feed 0,4 s;
- apagar só o próprio post (`WHERE citizenid = ?` conferido no servidor);
- URL de imagem aceita só prefixo `https://r2.fivemanage.com/` ou
  `https://i.fivemanage.com/` (o upload é feito pelo servidor);
- texto é renderizado com `textContent` (sem `innerHTML`), então não injeta
  HTML na NUI.

## 5. Pendências conhecidas

- `sv_lan false` deixa o servidor listado publicamente; quem clicar no
  navegador do FiveM bate no WAN fechado (`<IP-publico>:30120`). Não é
  problema do celular, mas confunde no teste: use
  `connect 192.168.1.1:30120`.
- Mensagem de voz continua desligada (precisa de `NPWD_AUDIO_TOKEN` e da URL
  corrigida).
- O atlas de emoji do unpkg só não é baixado porque o app Twitter está com
  emoji desligado; se religar, volta o request.
