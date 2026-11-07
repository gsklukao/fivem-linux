# AGENTS.md — srv1_deathscreen

## O que é
- Tipo: client + NUI (sem servidor). Depende do **statebag** do `qbx_medical`
  (`qbx_medical:deathState`: 1 vivo, 2 parada, 3 morto).
- Versão: 1.0.0 · instalado em `/opt/fivem/server-data/resources/[local]/srv1_deathscreen`
- Fonte da verdade: `$HOME/FIVEM/resources/local/srv1_deathscreen` (instalar com
  `scripts/install-local.sh srv1_deathscreen`).
- Regra da morte (tempos, revive, respawn, IML) é do `qbx_medical`; aqui só
  tela + bloqueio.

## Mapa
```text
├── fxmanifest.lua       ui_page, files, shared config
├── shared/config.lua    tempos (espelham qbx_medical) + cooldown do EMS
├── client/main.lua      statebag, bloqueios, foco NUI, callbacks
└── html/                index/style/app vanilla + fontes locais
```

## Regras locais
- **Não** abrir/fechar a tela por evento da vida: use o statebag
  `qbx_medical:deathState`. Eventos locais de outro resource não chegam.
- **Sem CDN** e **sem `backdrop-filter`** (mesmo motivo do `srv1_hud`).
- A cena é full-screen (`html/style.css`); o ECG e a van do IML são CSS/SVG,
  sem imagem externa. No estado `DEAD` a classe `is-dead` e a seção
  `#transport` são ligadas pelo `app.js`.
- Toda chamada a `npwd`, `pma-voice`, `ox_target`, `ox_inventory`, `srv1_hud`
  e `ox_lib` vai em `pcall`/guard de `GetResourceState`: o recurso precisa subir
  sem eles.
- O E é tratado no HTML (foco da NUI) e volta por `RegisterNUICallback`
  (`giveUp`, `skipDeath`, `callEms`). O E do jogo fica liberado só como
  fallback do `qbx_medical`.
- Ao mudar a ordem/valores de bloqueio, lembre do **fechamento** em
  `unblockAll()` — telefone/mute precisam voltar.
- Se mexer no tempo da parada, ajuste `qbx_medical/config/client.lua`
  (`laststandReviveInterval`) **e** `shared/config.lua` aqui.

## Onde mais olhar
- `docs/_lab/f4o-tela-de-morte.md` — regra, bloqueios e roteiro de teste.
- `patches/qbx_medical-f4o-tela-morte.patch` — export `GiveUpLastStand` e
  evento `skipDeath`.
