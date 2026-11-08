# F4q — Interação única (celular × inventário × HUD) e rádio de música

- Data: 2026-11-08
- Resources: `ox_inventory` 2.48.1 (patch), `npwd` 3.15.1-beta.2 (patch),
  `srv1_hud` (local), `srv1_noradio` (novo, local)
- Patches: `patches/ox_inventory-f4q-ui-exclusiva.patch`,
  `patches/npwd-f4q-ui-exclusiva.patch`
- Auditoria: `docs/AUDITORIA/2026-11-auditoria-base.md` (A-02/A-03)

## 1. Problema

`npwd` e `ox_inventory` abrem com `SetNuiFocus(true,true)` +
`SetNuiFocusKeepInput(true)`. O `keepInput` é necessário para andar com o
celular aberto, mas faz os **keybinds continuarem chegando ao jogo**:

- celular aberto + `F2` → inventário abre por cima;
- inventário aberto + `F1` → celular abre por cima.

Além disso, fechar o celular com um campo do Instagram/WhatsApp focado podia
não disparar o `blur`; a thread `srv1Typing` (F4j5) continuava desabilitando
W/A/S/D e o personagem parava de andar mesmo com o celular fechado.

## 2. Correção

**`ox_inventory` (patch f4q)**
- `client.openInventory` não abre se `exports.npwd:isPhoneVisible()`.
- `openInventory`/`forceOpenInventory`/`viewInventory` chamam
  `exports.npwd:setPhoneDisabled(true)` ao abrir (o toggle do npwd vira no-op).
- `closeInventory` devolve o celular, exceto se o jogador não tem o item
  `phone` (mesma regra que já existia no `setPlayerData`).

**`npwd` (patch f4q)**
- `npwd:disableControlActions(false)` (emitido no close) e `onResourceStop`
  resetam `srv1Typing` e o foco.

**`srv1_hud` (local)**
- O menu do HUD não abre com celular visível nem com `LocalPlayer.state.invOpen`.

## 3. Rádio de música (`srv1_noradio`)

Resource client-only novo, `ensure` depois de `srv1_seatbelt`:
- `SetFrontendRadioActive(false)` no start (fecha a roda de rádio);
- enquanto `cache.vehicle`: `SetVehicleRadioEnabled(veh,false)` +
  `SetVehRadioStation(veh,'OFF')`;
- controles 81/82/85 desabilitados (próxima/anterior/roda).

`pma-voice` **não** é tocado: rádio de voz (frequência) continua.

## 4. Aplicar

```bash
# patches já aplicados no instalado; para reproduzir:
cd /opt/fivem/server-data/resources/[ox]/ox_inventory && patch -p1 < $HOME/FIVEM/patches/ox_inventory-f4q-ui-exclusiva.patch
cd "/opt/fivem/server-data/resources/[standalone]/npwd" && patch -p1 < $HOME/FIVEM/patches/npwd-f4q-ui-exclusiva.patch
scripts/install-local.sh srv1_noradio srv1_hud
systemctl restart fivem
```

## 5. Teste em jogo

1. Celular aberto + `F2` → inventário **não** abre.
2. Inventário aberto + `F1` → celular **não** abre.
3. Menu do HUD (`Config.Menu.key`) com celular aberto → não abre.
4. Focar o campo do WhatsApp, fechar o celular pelo botão → personagem anda.
5. Entrar no carro → nenhuma estação toca; `,` `.` `Q` não mudam nada.
6. Rádio de voz (`+radiotalk`) continua funcionando.

## 6. Pendências

- Broker `srv1_ui` (claim/release) para o modo coords do `mri_Qadmin` e para
  UIs futuras (ver auditoria A-06).
- Teste em jogo dos 6 itens acima.
