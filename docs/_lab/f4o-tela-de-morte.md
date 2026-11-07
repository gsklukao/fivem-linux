# F4o — Tela de morte (NUI) + bloqueio de interação

**Status:** ✅ aplicado (falta o teste em jogo)
**Data:** 07/11/2026
**Recurso:** `[local]/srv1_deathscreen` (novo)
**Patch:** `patches/qbx_medical-f4o-tela-morte.patch`

---

## 1. Regra

O `qbx_medical` continua dono da morte. O `srv1_deathscreen` só **observa** o
statebag `qbx_medical:deathState` e desenha a tela:

| Estado (`deathState`) | Tela | O que o jogador pode fazer |
|---|---|---|
| `2` — `LAST_STAND` (parada, 360 s) | "PARADA CARDÍACA / VOCÊ CAIU" + relógio 06:00 | **segurar E 5 s** = desistir (cai no cemitério) |
| `3` — `DEAD` (IML, 10 s) | "MORTE CONFIRMADA / VOCÊ MORREU" + relógio 00:10 | **segurar E 1,2 s** = adiantar o IML |
| `1` — `ALIVE` | fecha | tudo volta ao normal |

Na parada o botão **PEDIR SOCORRO** reenvia o alerta de EMS
(`hospital:server:ambulanceAlert`), com 45 s de carência no cliente.

## 2. O que fica bloqueado enquanto a tela está aberta

- **Teclado/mouse:** `SetNuiFocus(true, true)` (o HTML recebe as teclas; o jogo
  não) + `DisableAllControlActions(0)` todo frame, com **só o E liberado** como
  rede de segurança.
- **Telefone:** `npwd:setPhoneVisible(false)` e depois
  `npwd:setPhoneDisabled(true)` (nessa ordem — desabilitado, o npwd recusa
  fechar) e encerra chamada em andamento.
- **Voz:** `pma-voice` sem falar via `LocalPlayer.state.disableProximity = true`
  (o `addNearbyPlayers` para de montar os alvos de voz) e sem ouvir via
  `toggleMutePlayer` em todos os jogadores ativos (restaura só os que **nós**
  mutamos; `isPlayerMuted` poupa o mute manual). Rádio desligado por
  `setVoiceProperty('radioEnabled', false)`. Não usa `NetworkSetVoiceActive`
  (o README do pma-voice proíbe).
- **Interação:** `ox_target:disableTargeting(true)`, `ox_inventory:closeInventory()`
  e, com o foco da NUI, as keybinds (TAB, F1, Z, T…) não chegam ao jogo.
- **NUI do fundo (F4p):** fecha o menu do `srv1_hud` por export, os menus do
  `ox_lib` (contexto/alerta/input/menu/radial, via export), dispara o evento do
  radial do `qbx_radialmenu` e esconde o `textUI`; telefone e inventário já
  eram tratados.
- **Guarda:** a cada 500 ms reaplica foco, target e mutes (mata ESC e recursos
  que tentem reabrir algo). Ao fechar, reaplica tudo ao contrário.

## 3. Por que o patch

Com o foco da NUI, o `IsControlPressed(0, 38)` do `qbx_medical` não vê mais o
E. O patch só expõe o que já existia:

- `client/laststand.lua`: `exports('GiveUpLastStand', giveUpLastStand)` e
  `RegisterNetEvent('qbx_medical:client:giveUpLastStand')`.
- `client/dead.lua`: evento `qbx_medical:client:skipDeath` zera `DeathTime`
  (o `CheckForRespawn` respawna no próximo segundo).

Sem o patch o recurso ainda funciona: o `giveUp` cai no `KillPlayer` do
`qbx_medical` e o IML termina sozinho em 10 s.

## 3.1 Visual (F4p)

- **Tela cheia:** o card central virou uma cena de viewport inteira
  (`grid` topo / centro / IML / ações), com véu, vinheta e scanlines.
- **Batida no centro:** ECG grande (traço correndo) + brilho radial pulsando
  em ~1,6 s (lub-dub); no estado `DEAD` o ritmo desacelera.
- **IML:** a seção `transport` só aparece no `DEAD`: van com sirene piscando
  atravessa a faixa, estrada rolando e o rótulo `TRANSPORTANDO PARA O IML`.

## 4. Arquivos

```text
resources/local/srv1_deathscreen/
├── fxmanifest.lua
├── shared/config.lua     tempos (espelham qbx_medical), cooldown do EMS
├── client/main.lua       statebag, bloqueios, NUI callbacks
└── html/                 index/style/app (vanilla, fontes locais)
```

## 5. Teste em jogo

1. `/aheal` para sair de qualquer estado e conferir que a tela **não** abre.
2. Tomar dano até a parada (ou `/car` e atirar): tela abre, relógio 06:00,
   telefone/voz/inventário não respondem.
3. Segurar **E** 5 s: vai para o IML (tela muda para "VOCÊ MORREU", 00:10) e
   depois para o cemitério; ao voltar, telefone e voz funcionam.
4. Morrer de novo e deixar o relógio zerar: respawn automático no cemitério.
5. Ser reanimado por outro jogador (`/revivep`): a tela fecha na hora.
6. Testar em 1280×720, 1920×1080 e 2560×1080 (layout é `clamp`, sem scroll).
7. Abrir o menu `I` (ou o radial `Z`) e morrer: tudo fecha antes da cena e o
   menu do HUD não volta por cima da tela de morte.

## 6. Limites conhecidos

- O relógio é desenhado pelo cliente (o `qbx_medical` não exporta
  `LaststandTime`). Se o `laststandReviveInterval` mudar, ajuste
  `shared/config.lua`.
- Ao reviver, o `ox_target` é reabilitado globalmente (não guardamos o estado
  anterior).
- `radioEnabled` volta `true` no revive (pma-voice não tem getter).
