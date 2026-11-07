# F4d - Policia, ficha, multas, mandados, pontos na CNH

**Status:** 🔨 Em andamento  
**Recurso:** `qbx_police`  
**Data inicio:** 31/10/2026  
**Objetivo:** Ter abordagem coerente com nosso sistema de documentos + ficha criminal + multas + integração com CNH/`srv1_documentos`.

## 1) Estado atual

| Item | Status | Obs |
|---|---|---|
| `qbx_police` instalado em `[qbox]/qbx_police` | ✅ | Subiu limpo no boot (19 resources) |
| Adicionado ao `server.cfg` + `templates/server.cfg` | ✅ | Após `qbx_idcard` |
| `srv1_selftest` | ✅ 50/50 | 33 eram desta fase; +17 das fases seguintes (garagem, documentos, CNH, ACE) |
| Integração com `qbx_idcard` (pedido de documentos) | ✅ | Feito em F4c.1 |
| **Setjob / permissões de admin** | ✅ | Corrigido em 31/10 (§7) — `add_principal` + `add_ace group.admin admin allow` |
| Mensagens de admin em pt-BR | ✅ | Patch `qbx_core-f4d-locale.patch` (7 chaves faltando) |
| Multas/radar sem `Renewed-Banking` | ✅ | Patch `qbx_police-f4d-multas.patch` (§8) |
| CNH e licença sincronizadas | ✅ | Patch `qbx_police-f4d-licenca.patch` (`/grantlicense` e `/revokelicense`) |
| `qbx_police` em pt-BR completo | ✅ | Patch `qbx_police-f4d-locale.patch` (0 chaves faltando) |

## 2) O que precisamos mapear

| Funcionalidade | Esperado | Testado | Funciona? | Falhas/Ajustes | Obs |
|---|---|---|---|---|---|
| **Setjob Police** | Conseguir virar policial | [x] | ✅ | Corrigido em §7 | `/optin` + `/setjob me police 4` |
| **Pedir documentos** | Via menu/target ao abordar | [ ] | ? | | Nosso `qbx_idcard` já tem "Pedir documentos" via `ox_target`. Ver se conflita |
| **Ver documentos do abordado** | Ao aceitar o pedido, abrir carteira | [ ] | ? | | Deve vir RG e/ou CNH |
| **Ficha criminal** | Abrir ficha do cidadão | [ ] | ? | | `qbx_police` costuma ter MDT/Menu Police |
| **Multas** | Aplicar multa com descrição | [ ] | ? | | **Prioridade:** descrição tem que ser MANUAL (não automática) |
| **Mandados** | Criar/visualizar/remover | [ ] | ? | | |
| **Algemas/Prisão** | Fluxo padrão | [ ] | ? | | |
| **Pontos na CNH** | Vincular pontos ao `metadata.cnh.points` | [ ] | ? | | Já temos no `srv1_documentos`. Precisa integração |
| **"Sem CNH" alerta** | Alertar ao ver documento/consultar | [ ] | ? | | Mostrar "Não possui CNH" quando não tiver `driver_license` ou `cnh` |
| **Porte de arma / grantlicense** | `grantlicense` funcional | [ ] | ? | | Vai ligar com IDEA-010 futuramente |
| **Veículo/Revistar** | Revistar, apreender itens | [ ] | ? | | |

## 3) Ideias pra deixar coerente com o servidor

- **Multa com descrição livre:** Quando aplicar multa, o campo "motivo/razão" deve ser editável pelo policial. Nada de mensagem fixa automática só por "não tem CNH". A multa sai da **abordagem + contexto**.
- **Pontos na CNH:** Ao multar por infração de trânsito (ex: excesso, dirigir irregular), permitir adicionar pontos. Somar em `metadata.cnh.points` via nosso `srv1_documentos`. Suspensão entra depois quando fizer sentido.
- **Alerta sem CNH:** Ao pedir/ver documentos, exibir claramente: `CNH: Não possui` ou `CNH: AB - Pontos: X - Suspenso: Não`. Isso já fica fácil pois nosso `qbx_idcard` já puxa do `srv1_documentos`.
- **Não forçar "mostrar" ao pedir:** Continuar com o sistema que criamos. O cidadão **decide** aceitar/recusar. Perfeito pro RP.
- **Ficha limpa x ficha suja:** Deixar visível pro policial sem virar metagaming pra civil.

## 4) Plano F4d

| Ordem | Ação | Status |
|---|---|---|
| **1.** | **Mapeamento**: Logar com job police, abrir menu, ver todas as opções | 🔨 Em andamento |
| **2.** | **Documentos**: Testar "Pedir documentos" (nosso) x fluxo do `qbx_police`. Ver se duplicam ou funcionam juntos | [ ] |
| **3.** | **Multas**: Ver tela de multa. Testar descrição manual vs automática. Ajustar se necessário | [ ] |
| **4.** | **Ficha/mandados**: Testar criar ficha, aplicar mandato, consultar | [ ] |
| **5.** | **Integração CNH**: Ligar pontos na CNH via `srv1_documentos`. Alertar "sem CNH" na abordagem | [ ] |
| **6.** | **grantlicense**: Testar comando/ação pra liberar licenças | [ ] |
| **7.** | **Auditoria cliente/servidor**: Seguir [[ADR-001 - Cliente x servidor]] em qualquer ajuste | [ ] |
| **8.** | **Fechar F4d**: Após testes e ajustes, marcar como ✅ com commit | [ ] |

## 5) Arquivos importantes

- `server-data/resources/[qbox]/qbx_police/fxmanifest.lua`
- `server-data/resources/[qbox]/qbx_police/config/shared.lua`
- `server-data/resources/[qbox]/qbx_police/config/client.lua`
- `server-data/resources/[qbox]/qbx_police/client/`
- `server-data/resources/[qbox]/qbx_police/server/`
- `server-data/resources/[qbox]/qbx_police/html/` (MDT/UI)
- Nosso: `resources/local/srv1_documentos/` (CNH/pontos)

## 6) Notas

- Detran/Autoescola fica **para futuro** conforme combinado.
- Foco: deixar funcional e coerente com o sistema de documentos já criado.
- Qualquer coisa que for "forçado" pelo cliente será corrigida seguindo ADR-001.

## 7) `setjob` negado: "You are not opted in for admin duty" (31/10)

**Sintoma.** `setjob` não funcionava em lugar nenhum: console do txAdmin, F8 e
chat. A mensagem vinha em inglês.

**Duas causas somadas** (as duas precisam ser corrigidas juntas):

1. **`group.admin` vazio.** O `server.cfg` não tinha nenhum `add_principal`.
   A doc da F4 dizia que "o txAdmin entrega o dono como `group.admin`", mas isso
   só acontece **durante o recipe** (instalação). No boot, o txAdmin v8.1.2 não
   cria principal nenhum — conferido no bundle do monitor:
   `grep -c add_principal core/index.js` → `1`, dentro do `handleRecipe`.
   Sem principal, todo comando `restricted` (`/setjob`, `/car`, `/optin`…) é
   negado pelo engine.

2. **Faltava o ACE `admin`.** `add_ace group.admin command allow` libera o
   *engine* a executar o comando, mas o `qbx_core` tem uma segunda tranca:

   ```lua
   -- qbx_core/server/functions.lua:385
   function IsOptin(source)
       if not serverConfig.requireOptIn then return true end
       local license = GetPlayerIdentifierByType(source, 'license2') or ...
       if not license or not IsPlayerAceAllowed(source, 'admin') then return false end
       return GetPlayer(source).PlayerData.metadata.optin
   end
   ```

   Com `requireOptIn = true` (default do `qbx_core`) e **sem** o ACE `admin`,
   `IsOptin` sempre devolve `false` → `checkOptin` corta o comando e notifica
   `error.not_optin`. Pior: o `/optin` em si também é `restricted` e o
   `ToggleOptin` faz o mesmo teste — então o `/optin` "não faz nada" e o
   jogador entra num loop.

**Correção aplicada** (`server.cfg` + `templates/server.cfg`):

```cfg
add_principal identifier.license2:0123456789abcdef0123456789abcdef01234567 group.admin
add_principal identifier.fivem:1000000 group.admin
add_ace group.admin admin allow
add_ace group.admin command allow
```

**Uso no jogo (F8 ou chat):**

```text
/optin                 -> "Você entrou em serviço como admin" (pt-BR, ver abaixo)
/setjob me police 4    -> grade 4 = Chief (isboss), defaultDuty = true
/job                   -> confere
```

**O console do txAdmin nunca serve para esses comandos.** `source = 0` não é
jogador: `IsOptin(0)` é `false` (por isso o "not opted in" no console) e o
`/job` estoura `qbx_core/server/commands.lua:271: attempt to index a nil value`
(era o erro visto às 23:41). O console serve para `restart <recurso>`,
`add_ace`, `status` — não para comando que precisa de jogador.

**Mensagem em inglês.** O `locales/pt-br.json` do `qbx_core` não tinha 7 chaves
(`not_optin`, `optin_set`, `command.optin.help`, `location_not_exist`,
`character_delete_failed`, `fetching_user`, `creating_user`); o `ox_lib` cai no
`locales/en.json` do próprio resource quando a chave falta. Corrigido pelo patch
`patches/qbx_core-f4d-locale.patch` (reaplicar depois de atualizar o
`qbx_core`).

**Prevenção.** `srv1_selftest` ganhou 3 checks (hoje 50/50) que falham o gate
se o ACE `command`, o ACE `admin` ou o principal do dono desaparecerem:

```text
[SELFTEST] OK    ACE group.admin command
[SELFTEST] OK    ACE group.admin admin
[SELFTEST] OK    ACE dono em group.admin
```

> Se trocar de PC/licença, atualizar `OWNER_LICENSE` em
> `resources/local/srv1_selftest/server.lua` **e** o `add_principal` do cfg.

**Referências do acervo:** `resource:resources/[qbox]/qbx_core/server/functions.lua`
(v1.24.1), `resource:resources/[qbox]/qbx_core/server/commands.lua`,
`project:docs/_lab/f4-qbox-mariadb.md#19` (§7.3, corrigida hoje).

---

## 8. Em serviço (onduty) e recursos de job

**Sintoma relatado:** dava para retirar o helicóptero da polícia sem bater
ponto.

**Causa:** o `/setjob` do `qbx_core` aplica `defaultDuty` do job. Todos os jobs
de `qbx_core/shared/jobs.lua` têm `defaultDuty = true`, então **entrar no job já
deixa o jogador em serviço** (`onduty = true`). O jogador não estava "de folga";
ele só não tinha passado pelo ponto. A checagem do client
(`client/job.lua`, zona de helicóptero/garagem) via `onduty` e liberava.

**Correções (F4f):**

| Onde | O que mudou |
|---|---|
| `patches/qbx_police-f4f-servico.patch` | `qbx_policejob:server:spawnVehicle` valida no **servidor**: `job.type == 'leo'` **e** `job.onduty`. Cobre garagem, impound e helicóptero (os 3 passam por esse callback) |
| `patches/ox_inventory-f4f-servico.patch` | shop com `groups` (arsenal, medicina, mecânica) exige `onduty`; aviso no cliente quando de folga |
| `patches/ox_inventory-f4f-servico.patch` | conserta `createBlip(blip, target.coords)` → `target.coords or target.loc`: o shop em formato `targets` estourava e **abortava a criação de todos os shops** (era o arsenal sem menu) |

**Como testar de folga:** ir ao ponto de **Bater Ponto** (`440.085, -974.924`)
e usar; o `qbx_police` alterna `QBCore:ToggleDuty`. Depois disso o helicóptero,
a garagem, o impound e o arsenal devem recusar.

> **TODO PRODUCAO:** registrar log de retirada/devolução de viatura e de compra
> no arsenal (quem, quando, modelo, placa) — pedido do dono em 01/11. Fica para
> a fase de logs (F4g), junto com o log de `setjob`.

## 8) Correções aplicadas em 01/11/2026 (antes do teste do jogador)

O `qbx_police` de upstream assume o **`Renewed-Banking`** para depositar a multa
na conta `police`. Esse resource **não está instalado** (o banco é a F4e), e o
resultado era pior que "multa não paga":

| Fluxo | Antes | Depois |
|---|---|---|
| `police:server:Radar` | removia o dinheiro e estourava em `exports['Renewed-Banking']` | valida o índice do radar, remove o dinheiro e segue |
| `police:server:BillPlayer` | idem (sem estorno) | valida `price` (número, faixa) e segue |
| `police:server:IssueFine` | estornava a multa inteira quando o banco não existia | multa fica válida; só não há repasse para a corporação |

O repasse virou função local `depositToPoliceAccount(amount)`:
`GetResourceState('Renewed-Banking') ~= 'started'` → retorna `false` sem erro;
se o banco existir, tenta o depósito com `pcall`. Quando a F4e entrar, nenhum
patch novo é necessário.

Licença: `/grantlicense driver` cria também o `metadata.cnh`
(`srv1_documentos:EnsureCNH`) e `/revokelicense driver` marca a CNH como
suspensa (`srv1_documentos:RevokeCNH`). Antes, revogar deixava o documento
válido na mão do jogador.

### Ainda falta na F4d

| Item | Situação |
|---|---|
| Ficha criminal / histórico | ❌ só `metadata.criminalrecord = { hasRecord, date }` |
| Mandados | ❌ feature não existe no `qbx_police` |
| Pontos na CNH por infração | ❌ `metadata.cnh.points` existe, ninguém soma |
| `qbx_evidence` | ❌ não instalado; evidência básica em `qbx_police/client/evidence.lua` (os eventos `evidence:server:*` são tratados dentro do próprio `qbx_police`, então o resource separado é opcional) |
| Proveniência | ⚠️ `qbx_policejob-main.zip` é snapshot da branch `main` (sem commit fixo); SHA registrado em `/opt/fivem/packages/SHA256SUMS` |

## 9) Prisão (`qbx_prison`) — instalada em 01/11/2026

O `qbx_police` chama `exports.qbx_prison:JailPlayer/ReleasePlayer` quando o
resource está rodando; sem ele só existia o fallback
`police:client:SendToJail` (teleporta, sem cela, sem cantina, sem trabalho).

| Item | Valor |
|---|---|
| Origem | `Qbox-project/qbx_prison` @ `977634b` (branch `main`) |
| Pacote | `/opt/fivem/packages/qbx_prison-main.zip` (SHA no `SHA256SUMS`) |
| Estado do repo | **arquivado**, descrição "Not Maintained" (último código real: 24/06/2024) |
| Patch | `patches/qbx_prison-f4d.patch` |
| Itens | `patches/ox_inventory-f4d-prison-itens.patch` (`electronickit`, `gatecrack`) |
| `ensure` | logo depois de `qbx_police` no `server.cfg` |

Dois bugs reais apareceram no primeiro start, ambos corrigidos no patch:

1. `SCRIPT ERROR @qbx_prison/server/main.lua:123: No such export RegisterShop
   in resource ox_inventory`. Não é versão errada: o `ox_inventory` registra os
   exports do módulo de lojas **depois** de "Started resource" (no log,
   "Inventory has loaded 225 items" vem depois). O `RegisterShop('Canteen')`
   estava no escopo do arquivo → virou `CreateThread` com retry (100 × 200 ms) e
   `pcall`. A cantina é opcional; não vale derrubar o resource.
2. `Warning: could not load 'locales/pt-br.json'` — o upstream tem `pt.json`
   (pt-PT) e o servidor roda `setr ox:locale "pt-br"`. Sem isso o preso via
   chave crua (`success.time_cut`). `locales/pt-br.json` novo, mesmas 50 chaves
   do `en.json`.

Também ficou um guard em `ox_doorlock` (não instalado): o hack do portão
chamava `exports.ox_doorlock:setDoorState` direto e estourava. Agora a fuga
funciona degradada — o portão não abre — até o `ox_doorlock` entrar (F4d
seguinte, ver "Recursos pendentes" no `README.md`).

Verificação: `srv1_selftest` ganhou 4 checks (`recurso qbx_prison`, `export
qbx_prison:JailPlayer`, itens `electronickit`/`gatecrack`) → **54/54 ok**, 0
erro de script no boot. O teste com jogador (prender/soltar/cantina/trabalho)
ainda não foi feito.

## 10) Portão da prisão (`ox_doorlock`) — 01/11/2026

| Item | Valor |
|---|---|
| Origem | `overextended/ox_doorlock` **v1.23.0** (release `ox_doorlock.zip`) |
| Pacote | `/opt/fivem/packages/ox_doorlock.zip` (SHA no `SHA256SUMS`) |
| Tabela | `ox_doorlock` (`sql/ox_doorlock.sql`) |
| `ensure` | **depois** do `qbx_core` |

**Ordem importa.** O `ox_doorlock` detecta o framework no load (`es_extended`,
`ND_Core`, `ox_core`, `qbx_core`). Com ele antes do `qbx_core` o log sai
`no compatible framework was loaded, most features will not work` — sem erro
visível, só permissões/`groups` mortos. Ficou logo depois do `ensure qbx_core`.

Três portas criadas na tabela (IDs que o `qbx_prison` usa em
`client/prisonbreak.lua`: `gatekey` 13, 14, 15):

| ID | Nome | Coords | Modelo |
|---|---|---|---|
| 13 | prison gate 1 | 1845.99, 2604.7, 45.58 | `741314661` (`prop_gate_prison_01`) |
| 14 | prison gate 2 | 1819.47, 2604.67, 45.56 | idem |
| 15 | prison gate 3 | 1804.74, 2616.311, 45.61 | idem |

`state:1` (trancada), `groups: { police: 0 }`. O hash do modelo veio de config
de qb-doorlock da mesma região — **validar em jogo**: `/doorlock` perto do
portão mostra/edita a porta mais próxima; se o modelo estiver errado, a porta
não some do lugar e é só corrigir o `id` no banco.

## 11) Hack do portão sem `mhacking` — 01/11/2026

O `qbx_prison` chamava `mhacking:start` no hack do portão
(`client/prisonbreak.lua:60-61`). O `mhacking` não tem upstream mantido (só
reuploads de terceiros) e não estava instalado, então o portão ficava sem
minigame: o progresso do `electronickit` terminava e nada acontecia.

Trocado por `lib.skillCheck` do `ox_lib` (3 rodadas — fácil/média/difícil,
teclas `WASD`), mantendo o mesmo contrato `onHackDone(sucesso)`:

```lua
onHackDone(lib.skillCheck({ 'easy', 'medium', 'hard' }, { 'w', 'a', 's', 'd' }))
```

Patch: `patches/qbx_prison-f4d1-skillcheck.patch` (aplicar depois do `-f4d`).
O `TriggerEvent('mhacking:hide')` saiu junto.

Validar em jogo: com `electronickit` + `gatecrack`, no portão 13/14/15, o
skillcheck deve aparecer e, no sucesso, o portão abre (`ox_doorlock` ids
13/14/15).
