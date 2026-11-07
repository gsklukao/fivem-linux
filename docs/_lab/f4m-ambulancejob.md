# F4m — Hospital (EMS): `qbx_ambulancejob` + interior do Pillbox

**Status:** ✅ instalado e no ar (falta o teste de morte/respawn no jogo)
**Data:** 07/11/2026
**Recursos:** `[qbox]/qbx_ambulancejob` **1.0.0** (`Qbox-project/qbx_ambulancejob`
@ `0c2ca3c`, pacote `packages/qbx_ambulancejob-1.0.0.tar.gz`) ·
`[local]/srv1_hospital_ipl` **1.0.0** (nosso)
**Patches:** `qbx_ambulancejob-f4m-fix-load.patch`,
`ox_inventory-f4m-itens-medicos.patch`, `mri_Qadmin-f4m-revive-god.patch`

---

## 1. O bug que originou a fase

Morrer era **permanente**: o `qbx_medical` (F4i) só dispara
`qbx_medical:server:playerRespawned` (`server/main.lua:233`) e ninguém tratava
esse evento — quem responde por ele é o `qbx_ambulancejob`, que não estava
instalado. Sintomas:

- segurar **E** por 5 s ou esperar `deathTime` (300 s) não fazia nada;
- `metadata.isdead` ficava `true` no banco → no relog o
  `client/load-unload.lua:20` chamava `OnDeath()` e o personagem nascia morto;
- revive do **painel** disparava `hospital:client:Revive`,
  `qbx_medical:client:revive` e `QBCore:Client:Revive` — nenhum existe aqui
  (o certo é `qbx_medical:client:playerRevived` / export `Revive`);
- `/god` **não existia** em resource nenhum (só a ACE `god`; o godmode do
  `mri_Qadmin` era exclusivamente ação da aba Jogadores).

O personagem `JEN7XNKL` foi desbloqueado com
`JSON_SET(metadata,'$.isdead',false,'$.inlaststand',false,'$.health',200)`.

## 2. Dois estados de morte (regra do servidor)

| Estado | O que acontece | Inventário |
|---|---|---|
| **Desmaiado** (`LAST_STAND`) | `firstaid`/EMS revive (`/revivep`) | **mantém** |
| **Morto** (`DEAD`) | respawn no **cemitério** (E por 5 s ou 10 s) | **cai numa bolsa no chão** (5 min), que outros podem pegar |

Reviver antes do respawn mantém tudo; só o respawn limpa o inventário.

> **F4n** refinou isso: o revive de médico levanta **ferido** (vida 150, lesões
> mantidas) e o respawn final vai para o **cemitério**, sem cama e sem cobrança.
> Ver `f4n-morte-cemiterio.md`.

## 3. Instalação

```bash
git clone --depth 1 https://github.com/Qbox-project/qbx_ambulancejob  # 0c2ca3c
cp -a qbx_ambulancejob "/opt/fivem/server-data/resources/[qbox]/"
chown -R fivem:fivemadm ".../qbx_ambulancejob"
```

`server.cfg` (bloco F4m, logo depois do `ensure qbx_medical`):

```cfg
ensure srv1_hospital_ipl
ensure qbx_ambulancejob
```

Dependências já presentes: `qbx_core`, `qbx_medical`, `ox_lib`, `ox_inventory`,
`Renewed-Banking` (cobrança do `depositSociety`). `ox_target` só seria usado com
`useTarget = true` (padrão `false` → zonas/textUI do ox_lib, **não** é afetado
pelo alcance de 3 m do patch `f4k`). Nenhum SQL: usa o metadata do `qbx_medical`.
`locales/pt-br.json` já vem no resource.

## 4. Itens (`ox_inventory-f4m-itens-medicos.patch`)

| Item | Label pt-BR | Peso |
|---|---|---|
| `bandage` | Atadura | 115 |
| `firstaid` | Kit de primeiros socorros | 2500 |
| `ifaks` | Kit individual (IFAK) | 2500 |
| `painkillers` | Analgésico | 400 |

O `bandage` já existia, mas com bloco `client` (anim + `usetime`) — isso faz o
`ox_inventory` **consumir 1** e o `qbx_ambulancejob` remover **outro 1**
(dupla remoção) além de rodar duas animações. O patch deixa igual ao recipe
oficial do Qbox: só `label` + `weight`; quem consome é o
`qbx_core:CreateUseableItem` do hospital (`server/main.lua:192-204`).

Itens ficam no armário do hospital (`AmbulanceArmory`, preço 0) e o `bandage`
também é vendido no 24/7 por $5.

## 5. Interior do Pillbox (`srv1_hospital_ipl`)

O hospital do GTA V fica no estado **destruído** (`rc12b_default/destroyed`); o
interior limpo precisa ser pedido por IPL. Sem isso as camas/duty/armário do
`qbx_ambulancejob` (x ≈ 298..360, y ≈ -600..-583, z ≈ 43) ficam no vazio e o
respawn colocaria o jogador numa cama inexistente.

`client.lua` (15 linhas): `RemoveIpl` de `rc12b_destroyed`/`rc12b_default`/
`rc12b_fixed` e `RequestIpl` de `rc12b_hospitalinterior` +
`rc12b_hospitalinterior_lod` — mesma lista do pacote comunitário
*PillboxHospital-by-Jobscraft*, **sem** os `.ydr` de retextura (geometria
original da Rockstar). Se um dia entrar um MLO retexturizado, este resource sai.

## 6. Patch de carga (`qbx_ambulancejob-f4m-fix-load.patch`)

`server/main.lua:39` (`registerArmory` → `exports.ox_inventory:RegisterShop`)
estourava `No such export RegisterShop in resource ox_inventory` no boot: o
`ox_inventory` registra esse export **depois** do próprio "Started resource", e
o `ensure qbx_ambulancejob` roda antes. Efeito: **armário e stash do hospital
mortos**. O patch troca a chamada direta por `CreateThread` + retry (100 × 200 ms),
o mesmo padrão do `patches/qbx_prison-f4d.patch`.

## 7. Revive e `/god` (`mri_Qadmin-f4m-revive-god.patch`)

- `server/misc.lua`: os 4 caminhos de revive (jogador, todos, raio, self) passam
  por `reviveViaMedical(player)` → `exports.qbx_medical:Revive(player)`, com os
  eventos antigos só como fallback se o `qbx_medical` não estiver rodando.
- `server/commands.lua`: novo **`/god`** — `CheckPerms('qadmin.action.god_mode')`
  e dispara `mri_Qadmin:client:ToggleGodmode` (o client já faz o loop de
  `SetPlayerInvincible` e liga o state bag `god`). Master/`group.admin` passa.

Comandos que existem agora: `/revive <id>` e `/aheal`, `/kill` (qbx_medical,
`group.admin`), `/adm`, `/nc`, `/god` (mri_Qadmin), `/tp`, `/tpm`, `/car`,
`/dv`, `/setjob`, `/givemoney` (qbx_core).

## 8. Como testar

1. `/setjob <id> ambulance 4` e ir ao Pillbox (`311.18, -599.25, 43.29`): bater
   ponto, armário (`AmbulanceArmory`), stash, garagem de ambulância.
2. Morrer uma vez (arma/queda) → **desmaiado**; outro jogador com `firstaid`
   (`/revivep`) revive → levanta **ferido** (F4n) e **inventário intacto**.
3. Morrer de novo estando desmaiado → **morto**: segurar **E** por 5 s (ou
   esperar 10 s) → barra **"IML transportando o corpo..."** → respawn no
   **cemitério** (`-1722, -228, 55`), inventário **na bolsa do chão** (5 min) e
   **sem cobrança**. Para curar de verdade: check-in do hospital ($2.000) ou
   itens médicos.
4. Admin: `/god` (notifica "Ativado"), `/revive <id>` em quem está morto
   (cura total), aba Jogadores → Reviver.
5. Selftest: 74/74 (`recurso qbx_ambulancejob`, `srv1_hospital_ipl`,
   `ox_inventory: itens medicos`).

## 9. Limitações / TODO

- **Sem MLO retexturizado**: o interior é o original da Rockstar (limpo). Um
  MLO pago/retexturado (ex.: Gabz) pode substituir o `srv1_hospital_ipl`.
- `checkInCost = 2000` e `minForCheckIn = 2` mantidos do upstream: com menos de
  2 EMS de plantão o check-in faz tratamento automático.
- O hospital de **Paleto** (`-254.88, 6324.5, 32.58`) também está configurado no
  upstream; sem interior próprio ele funciona ao ar livre — remover do
  `config/shared.lua` se incomodar.
- `qbx_ambulancejob` não cria blips: quem marca hospital no mapa é
  `srv1_jobblips` (regenerar com `lua5.4 scripts/gen-pontos.lua` se quiser o
  ponto de duty no mapa).
- Não há teste automatizado de morte/respawn (só o selftest de recurso/itens).
