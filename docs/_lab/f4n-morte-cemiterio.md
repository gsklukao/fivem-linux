# F4n — Morte em dois estágios: parada de 360 s, revive ferido e cemitério

**Status:** ✅ aplicado e no ar (falta o teste em jogo)
**Data:** 07/11/2026
**Recursos:** `[qbox]/qbx_medical` (F4i) · `[qbox]/qbx_ambulancejob` (F4m)
**Patches:** `qbx_medical-f4n-parada-cemiterio.patch`,
`qbx_ambulancejob-f4n-cemiterio.patch`

---

## 1. Regra do servidor (o que o dono pediu)

| Estado | Gatilho | O que acontece | Inventário |
|---|---|---|---|
| **Parada cardíaca** (`LAST_STAND`) | vida chega a **0** | caído, desarmado, vida 150. Janela de **360 s** para ser reanimado. Segurar **E por 5 s** = desistir | mantém |
| **Reanimado por médico** | `firstaid` em outro jogador ou `/revivep` | levanta **ferido**: vida 150, lesões mantidas, sangramento -1 nível. Precisa de hospital ou item médico | mantém |
| **Morte definitiva** (`DEAD`) | 360 s vencidos, desistência (E 5 s) ou levar dano de novo caído | 10 s de transição com o informativo **“IML transportando”** (E 5 s adianta) e volta ao **cemitério**, sem cama e sem cobrança | **cai numa bolsa** no chão, que some em **5 min** |
| **Hospital (check-in)** | ir ao balcão do Pillbox | cura **total** (vida 200, lesões e sangramento zerados), 20 s deitado, $2.000 do banco (se não tiver, passa sem cobrança) | mantém |
| **Itens médicos** | usar no inventário | `bandage` corta sangramento, `ifaks` dá vida/analgésico, `painkillers` reduz dor | — |

Reviver **antes** da morte definitiva nunca apaga itens. Na morte definitiva o
inventário **inteiro** vai para uma **bolsa no chão** (drop do `ox_inventory`,
modelo `prop_med_bag_01b`): a bolsa aparece como **prop** no chão (não como
marcador/ícone) e, chegando perto, o alvo **“[E] Abrir bolsa”** (`srv1_drops`)
abre o inventário do drop para qualquer jogador pegar. A bolsa é removida
**5 min** depois.

## 2. O que mudou no `qbx_medical` (`qbx_medical-f4n-parada-cemiterio.patch`)

- `config/client.lua`: `deathTime` 300 → **10**; novos `woundedHealth = 150` e
  `woundedBleedReduction = 1`. `laststandReviveInterval` continua **360**.
- `server/main.lua`: `revivePlayer(player, options)` passa `options` adiante;
  `exports.qbx_medical:Revive(src, { wounded = true })` levanta ferido.
  Sem o segundo argumento continua curando tudo (admin, painel, hospital).
- `client/main.lua`: `playerRevived(options)` com `wounded`:
  - vida = `woundedHealth` (150) em vez de 200;
  - **não** chama `resetAllInjuries()`: lesões e sangramento continuam
    (só `BleedLevel - 1`);
  - zera `FadeOutTimer`/`BlackoutTimer` (senão desmaia de novo na hora) e
    reaplica `MakePedLimp()` (andar mancando);
  - notifica `info.revived_wounded` e chama `StopImlTransport()` (mata a barra
    do IML se o jogador foi revivido no meio da transição).
- `client/dead.lua`: `startImlTransport()` — ao entrar em `DEAD`, abre uma
  `lib.progressBar` de `deathTime` s (10 s) com o texto `info.iml_transport`
  ("IML transportando o corpo..."), `useWhileDead = true` e movimento travado.
  É **client-side**: só quem morreu vê a barra e a própria animação de caído.
  `StopImlTransport()` cancela a barra no revive (com guarda `progressActive`).
- `client/laststand.lua`: thread nova de **desistência** — segurar **E 5 s**
  durante a parada chama `EndLastStand()` + `OnDeath()` com `DeathTime = 0`,
  então cai direto no respawn do cemitério. `lib.showTextUI` mostra a dica
  (`info.give_up`) e `EndLastStand()` esconde.
- `locales/pt-br.json` + `en.json`: chaves `info.give_up`,
  `info.revived_wounded` e `info.iml_transport`.

**Deslogar e voltar:** já era o comportamento do upstream e continua —
`initDeathAndLastStand` chama `StartLastStand()` no load, que faz
`LaststandTime = laststandReviveInterval` (360). O contador **zera** ao
reconectar. Se estava `DEAD`, volta com `deathTime = 10` e cai no cemitério.

## 3. O que mudou no `qbx_ambulancejob` (`qbx_ambulancejob-f4n-cemiterio.patch`)

- `config/shared.lua`: novo `locations.cemetery = vec4(-1722.0, -228.5, 55.1, 150.0)`
  (cemitério de Los Santos, a leste da cidade — mesmas coordenadas usadas por
  scripts públicos de escavação de covas). **Editável** para outro ponto.
- `server/hospital.lua`: a função antiga virou `respawnInHospital` (só usada por
  preso, `injail > 0`, que continua indo para a cama da prisão). A nova
  `respawn`:
  - `dropInventoryBag(src)`: `exports.ox_inventory:CreateDropFromPlayer(src)`
    tira os itens do jogador e cria a **bolsa no chão** no local da morte
    (drop com `prop_med_bag_01b`, o `inventory:dropmodel` padrão). Qualquer
    jogador pode abrir; `SetTimeout(5 min)` chama
    `exports.ox_inventory:RemoveInventory(dropId)` e a bolsa some. Jogador é
    avisado com `info.items_dropped`. Só roda se `wipeInvOnRespawn`.
    No chão a bolsa é **prop**, não marcador: `setr inventory:dropprops "true"`
    no `server.cfg` troca o `DrawMarker` do `ox_inventory` pelo modelo de
    `inventory:dropmodel`, e o `srv1_drops` registra a zona do `ox_target`
    ("Abrir bolsa") no drop — o `ox_inventory` sozinho só abre drop pela tecla
    do inventário (TAB) a menos de 1,2 m;
  - manda o client para o cemitério;
  - o client avisa `qbx_ambulancejob:server:cemeteryRevive` depois de teleportar;
    o servidor só revive se o jogador foi mandado por ele (`cemeteryRespawning`)
    e está a **≤ 20 m** do cemitério (impede revive fora do fluxo);
  - fallback de 3 s se o client não avisar.
- `client/hospital.lua`: `qbx_ambulancejob:client:cemeteryRespawn` — fade out,
  `NetworkResurrectLocalPlayer` no cemitério, fade in.
- `server/main.lua`: `hospital:server:RevivePlayer` (o procedimento do médico,
  via `firstaid`/`/revivep`) chama `Revive(..., { wounded = true })` e **recusa**
  paciente já em `DEAD` (passou dos 360 s): aí ele vai para o cemitério.
- `locales/*`: `info.respawn_revive` não fala mais em "$2.000" (o respawn é no
  cemitério, sem cobrança).

## 4. Como testar

1. Tomar dano até a vida zerar → parada: aparece a dica "Segure [E] por 5s para
   desistir". Vida 150, desarmado, sem controle.
2. Outro jogador com `firstaid` (`/revivep`) reanima → levanta **ferido** (vida
   150, mancando, sangrando um pouco), inventário intacto.
3. Ir ao balcão do Pillbox e fazer check-in → cura total ($2.000).
4. Repetir a parada e segurar **E 5 s** → morte definitiva → barra
   **"IML transportando o corpo..."** por 10 s (só você vê) → cemitério
   (`-1722, -228, 55`), inventário vazio.
5. Na hora da morte, olhar o chão no local: deve ter uma **bolsa**
   (`prop_med_bag_01b`) como prop, com o alvo **[E] Abrir bolsa**. Outro
   jogador abre e pega os itens; a bolsa some sozinha depois de **5 min**.
6. Repetir e esperar os **360 s** → mesma coisa (10 s de transição ou E 5 s).
7. Deslogar durante a parada e voltar → contador volta a 360 s.
8. Preso (`injail > 0`) morrendo → continua indo para a cama da prisão.

## 5. Limitações / TODO

- Não há teste automatizado de morte/respawn (só o selftest de recursos).
- A bolsa é o drop nativo do `ox_inventory`: se o jogador morrer com o
  inventário vazio, nenhum drop é criado. O modelo é o convar
  `inventory:dropmodel` (padrão `prop_med_bag_01b`) e o tempo de 5 min é fixo
  no código (`BAG_LIFETIME` em `server/hospital.lua`).
- O prop da bolsa é criado **por cliente e só a até 30 m** (comportamento do
  `ox_inventory` com `dropmodel`): de longe não existe prop para renderizar.
  O alvo `[E]` do `srv1_drops` vale a até 2 m (teto global de 3 m do F4k).
- A bolsa só é removida pelo `SetTimeout`; se o resource for reiniciado antes
  dos 5 min, ela fica no chão até alguém esvaziar (comportamento do
  `ox_inventory`, que não expira drops sozinho).
- O `qbx_ambulancejob` mostra o texto de "pedir ajuda" só depois de 300 s de
  parada (`client/config.lua laststandTimer`), mas o `/revivep` funciona em
  qualquer momento da janela de 360 s.
- O cemitério é um ponto fixo em `config/shared.lua`; se entrar um MLO de
  cemitério no futuro, basta ajustar as coordenadas.
- `checkInCost = 2000` só é cobrado no check-in do hospital; o cemitério é
  gratuito.
