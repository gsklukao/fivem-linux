# AGENTS.md — srv1_hud

## O que é
- Tipo: client + NUI (framework qbx_core/ox_lib), sem lógica de servidor.
- Versão: 1.0.0 · instalado em `/opt/fivem/server-data/resources/[local]/srv1_hud`
- Fonte da verdade: `$HOME/FIVEM/resources/local/srv1_hud` (instalar com
  `scripts/install-local.sh srv1_hud`).
- Substitui o `qbx_hud` (desativado no `server.cfg`).

## Mapa
```text
srv1_hud/
├── fxmanifest.lua       deps (ox_lib, qbx_core), ui_page, files
├── shared/config.lua    tema, ticks, blocos, unidades, minimapa
├── client/
│   ├── status.lua       vida/colete + statebags hunger/thirst
│   ├── vehicle.lua      só devolve dado com cache.vehicle
│   ├── voice.lua        pma-voice (proximity + MumbleIsPlayerTalking)
│   ├── compass.lua      rumo 0=norte + rua/bairro (cache 1s)
│   ├── minimap.lua      apply('square'|'circle') a quente
│   ├── menu.lua         KVP srv1_hud:settings + callbacks
│   ├── sound.lua        HUD.sound + zíper do inventário (invOpen)
│   └── main.lua         thread única, dirty check, 1 msg/tick
├── html/                NUI vanilla (index/style/app/audio) + fonts e .ogg locais
└── stream/              squaremap/circlemap/minimap .ytd (do qbx_hud, MIT)
```

## Regras locais
- **Sem CDN.** Fonte, ícone e CSS são locais; não adicionar `<script src="http...">`.
- **Som** só por `HUD.sound(nome)` (`html/audio.js` toca `html/audio/<nome>.ogg`).
  Os áudios são CC0 e a origem fica em `html/audio/LICENSE.md`; por serem
  event-driven, não entram no tick do `build()`.
- Um `SendNUIMessage` por tick: quem adicionar bloco novo entra no `build()`
  de `client/main.lua`, não cria thread própria.
- **Sem `backdrop-filter`** no HUD (o CEF recomputa o desfoque a cada frame e
  derruba o FPS — ver `docs/BUGS/srv1-hud-bussola-travando.md`). Use
  `--panel` opaco + borda; blur só no menu.
- HUD é só leitura. Dinheiro, item, permissão e metabolismo continuam no
  `qbx_core`/server.
- Cinto: o HUD só lê `LocalPlayer.state.seatbelt`; quem alterna é o
  `srv1_seatbelt` (tecla B). Não criar cinto aqui.
- Dinheiro nativo do GTA: `HideHudComponentThisFrame(3/4/13)` em
  `client/main.lua` (o saldo segue no inventário/banco).
- Não abrir o menu no `main.lua`: keybind e NUI ficam em `client/menu.lua`.
- Ao mudar a forma do minimapa, use `HUD.minimap.apply()` (ele cuida do
  `AddReplaceTexture` + `SetMinimapComponentPosition`).
- Fome/sede: os limites (4h, carência 40 min, dano 4 min) estão no patch
  `patches/qbx_core-f4h-metabolismo-carencia.patch`, não aqui.

## Onde mais olhar
- `patches/ox_inventory-f4s-inv-type.patch` — publica `invType` (fonte do som
  por família: mochila, baú, porta-malas, porta-luvas, clique).
- `docs/_lab/f4h-hud-radial.md` — fase do HUD e do radial.
- `docs/DECISOES/ADR-006-srv1-hud.md` — por que substituímos o qbx_hud.
