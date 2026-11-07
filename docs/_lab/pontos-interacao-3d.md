# Pontos de interacao 3D — cone invertido + texto de longe

**Status:** ✅ implementado (aguardando teste do jogador)
**Data:** 01/11/2026
**Recursos:** `srv1_jobblips` **1.3.0** (local) + `srv1_ilegal` **1.0.0** (novo)
**Patch:** `patches/ox_inventory-f4g-shops.patch`

---

## 1. O problema

Depois da F4f o jogador levou **muito tempo para achar o ponto de bater ponto**
da policia. Motivo:

- o `qbx_police` so mostra o `textUI` ("Entrar em servico") quando o jogador
  entra numa caixa de **2 x 2 x 2 m** — sem marker, sem texto, sem nada no mapa
  a nao ser um blip de curto alcance;
- o `ox_inventory` mostra o "abrir loja" a **1,2 m** do balcao;
- o `srv1_jobblips` 1.2.0 desenhava um cilindro (marker tipo 1) colado no piso e
  o nome so a partir de 18 m — e so nos pontos que estavam escritos a mao no
  config;
- havia ponto **inventado** no config (`Delegacia - Atendimento`,
  `425.13, -979.55`) que nao existia em config de resource nenhum;
- o **Mercado Negro** (`BlackMarketArms`) vinha com `targets = { }` e, com
  `inventory:target "true"`, o `ox_inventory` nao cria zona nenhuma: a loja
  estava **morta** (sem marker, sem textUI, sem menu).

## 2. O que mudou

| Antes (1.2.0) | Depois (1.3.0) |
|---|---|
| marker tipo 1 (cilindro) no piso | **`MarkerTypeUpsideDownCone` (0)** flutuando 1,5 m acima do piso |
| texto a ate 18 m | texto a ate **30 m**, com fade no fim |
| lista escrita a mao (44 pontos) | lista **gerada** da config dos resources donos (99 pontos) + ajustes a mao |
| ponto inventado da delegacia | removido |
| Mercado Negro invisivel/morto | `srv1_ilegal` + `/ilegal` (ver §5) |

O `Config.MarkerType = 0` e global: trocar para 1 volta o cilindro em todos os
pontos de uma vez. Cada `tipo` (servico, garagem, loja, roupa, arma, apreensao)
tem escala e cor proprias em `Config.MarkerPresets`.

## 3. Lista gerada (`shared/pontos.lua`)

`scripts/gen-pontos.lua` le a config **real** dos resources donos e escreve
`resources/local/srv1_jobblips/shared/pontos.lua`:

| Fonte | O que entra |
|---|---|
| `qbx_police/config/shared.lua` | duty (bater ponto), vehicle (garagem), impound, helicopter, trash, fingerprint |
| `qbx_garages/config/server.lua` | `accessPoints` das garagens **sem** `groups` (as de job/gangue ficam de fora) |
| `qbx_cityhall/config/shared.lua` | prefeitura |
| `qbx_vehicleshop/config/shared.lua` | PDM, Marina, Air Shop |
| `illenium-appearance/shared/config.lua` | lojas de roupa, barbearia, tatuagem, cirurgiao |
| `ox_inventory/data/shops.lua` | 24/7, bebidas, YouTool, Ammunation, arsenal, medicina |
| `ox_inventory/data/stashes.lua` | armarios pessoais (policia/EMS) |

Resultado: **99 pontos** (82 publicos + 17 de job: police 15, ambulance 2).

```bash
lua5.4 scripts/gen-pontos.lua
```

> Rodar de novo depois de mudar qualquer uma dessas configs. O arquivo gerado
> **nao** se atualiza sozinho.

O `BlackMarketArms` fica **fora** da lista de proposito (§5).

## 4. Merge com o config manual (`shared/merge.lua`)

Ordem do `fxmanifest`: `config.lua` → `pontos.lua` → `merge.lua`.

- coordenada repetida (ate 0,5 m) e descartada — o nome curado a mao vence
  (`Garagem Pillbox` em vez de `Pillbox Garage Parking`);
- ponto gerado **nao ganha blip**: os blips continuam curados no config manual
  e no resource dono (qbx_garages, illenium-appearance...). O gerado acrescenta
  **marker + texto**;
- job que nao existe em `Config.Jobs` fica de fora (nao inventa job).

Conferido no merge: **83 pontos publicos** (82 gerados + hospital) e
**police 15 / ambulance 5**, sem coordenada duplicada.

## 5. Mercado Negro (`/ilegal`)

O `BlackMarketArms` nao tem `targets` (patch §6). Quem cria a interacao e o
`srv1_ilegal`:

1. jogador digita **`/ilegal`** no chat;
2. o **servidor** confere o job (`Config.TiposBloqueados = { 'leo' }`,
   `Config.JobsBloqueados = { 'police' }`), alterna revelado/escondido e avisa
   o cliente;
3. o cliente desenha cone vermelho + texto "Mercado Negro" (60 m / 45 m);
4. a 3 m aparece **[E] Abrir Mercado Negro**;
5. o cliente **pede** (`srv1_ilegal:server:abrir`), o **servidor** confere de
   novo job + distancia e chama
   `exports.ox_inventory:forceOpenInventory(src, 'shop', { type = 'BlackMarketArms', id = 1 })`.

`/ilegal` e toggle: digitar de novo esconde o ponto.

## 6. Patch `ox_inventory-f4g-shops.patch`

Dois shops com `targets = { }` (tabela vazia = verdadeira em Lua) ficavam sem
zona nenhuma quando `inventory:target "true"`:

| Shop | Correcao |
|---|---|
| `Medicine` (balcao do hospital) | `targets` ganhou a caixa do balcao (`loc` = a coordenada que ja estava em `locations`) |
| `BlackMarketArms` (Mercado Negro) | `targets` vazio **removido**: sem zona, so abre pelo `/ilegal` |

Aplicar:

```bash
cd "/opt/fivem/server-data/resources/[ox]/ox_inventory"
patch -p1 < $HOME/FIVEM/patches/ox_inventory-f4g-shops.patch
```

## 7. Como testar

1. Entrar como policia (`/setjob me police 4`) e ir para Mission Row
   (`440.085, -974.924, 30.689`).
2. De longe (~30 m) ja deve aparecer **"Bater Ponto / Servico"** em texto 3D e o
   **cone invertido** flutuando. Sem precisar procurar.
3. Conferir que o resto da delegacia tambem tem texto/cone: vestiario, arsenal,
   armario, impound, garagem, helicoptero, lixeira, digitais.
4. Sair da delegacia e ver lojas (24/7, Ammunation, roupa, barbearia, tatuagem),
   garagens, prefeitura e hospital com o mesmo visual.
5. Mercado Negro: digitar `/ilegal` → aparecer o ponto vermelho em
   `309.09, -913.75, 56.46`; ir ate la, **E** abre a loja; `/ilegal` de novo
   esconde.
6. Como policia, `/ilegal` deve responder "Voce nao tem contato com o Mercado
   Negro.".

## 8. Limitacoes / TODO

- **Nao ha teste automatico do visual** (so o selftest de recurso: 50/50).
- O cone aparece **atraves de parede** se o ponto estiver a menos de 40 m e o
  jogador do outro lado da parede. Nao ha raycast por ponto (custo/beneficio).
- O `/ilegal` e por sessao: caiu/reconectou, precisa digitar de novo.
- O `srv1_ilegal` **nao** cria log de compra (entra na fase de logs, F4g).
- `Medicine` ganhou a caixa do balcao, mas o **job ambulance** ainda nao tem
  resource proprio (a F4d/F4f nao instalou `qbx_ambulancejob`).

## 9. Alcance unico de 3 m (`ox_target`, F4k)

Pedido: "toda interacao que existir fica visivel ao chegar a 3 metros". Antes
disto o raio era coisa de cada resource: `ox_target` default **2 m** por opcao
(`client/defaults.lua`) e **7 m** quando a opcao nao declara nada
(`shouldHide`), e zona com `zone.distance` propria. Resultado: interacao
aparecendo a 7 m num ponto e a 2 m no vizinho.

Patch `patches/ox_target-f4k-distancia-3m.patch` (ox_target 1.18.1):

| Onde | Antes | Depois |
|---|---|---|
| `client/main.lua` `shouldHide` | `distance > (option.distance or 7)` | `distance > maxInteractDistance` |
| `client/utils.lua` sprite/olho da zona | `(zone.distance or 7) < 7` | `zoneDistance <= maxSpriteDistance` |

O teto vem de convar, lida no boot do resource:

```cfg
setr ox_target:maxDistance "3.0"   # server.cfg, bloco F4
```

- Vale para **toda** opcao (entity, model, zone) e tambem para o "pressionavel":
  o loop que monta a lista so envia a NUI o que passou no `shouldHide`.
- O `distance` declarado pelo resource e **ignorado** — e isso que uniformiza em
  3 m. Opcao pensada para 7 m (zona de loja/garagem) cai para 3 m; opcao pensada
  para 1,2 m sobe para 3 m.
- Para afrouxar sem reaplicar patch: mudar a convar (ex.: `"4.0"`) e reiniciar
  `ox_target`. Restart **completo** e o recomendado, porque quem registra zona
  no boot (garagem, lojas, prefeitura) so recria a zona no start do resource.
- Nao afeta os markers/texto 3D do `srv1_jobblips` nem o `/ilegal`: esses usam
  `DrawMarker` + texto proprio, com raio de leitura a 30/60 m (secoes 2 e 5).

**Status:** aplicado no servidor em 06/11/2026 (restart completo, 0 falha no
selftest); falta o teste visual do jogador (aproximar de um ponto e conferir
que a opcao so aparece a 3 m).

