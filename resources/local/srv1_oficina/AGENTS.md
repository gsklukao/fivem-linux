# AGENTS.md — srv1_oficina

## O que é
- Tipo: client + server, Qbox, com NUI. Versão: 0.16.3.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_oficina`.
- Depende de `qbx_core`, `oxmysql`, `ox_lib`.

## Mapa
```text
srv1_oficina/
├── config.lua          bases de potência/peso, pneus, injeção
├── server/main.lua     lê veículo, build, peças, desgaste, reparo e upgrade
├── client/main.lua     /oficina
├── client/panel.lua    ponte NUI + aplica build no veículo
├── client/shop.lua     NPC/blip da oficina
├── client/dyno.lua     sessao de dinamometro
├── client/props.lua    box da oficina
├── client/showcase.lua showroom 3D
├── client/office.lua   sala do dono (props + acesso)
├── client/workshop.lua props do dono no terreno (compra/remoção)
└── web/                painel (HTML/CSS/JS/canvas) + audio.js e assets/audio/*.ogg
```

## Regras locais
- Serve para orientar: potência/peso são estimativa de config, não telemetria real.
- Dinamômetro: o resultado (hp, pico, curva) é do server (`dynoStart`); o client e
  o `web/app.js` só repetem a mesma curva de RPM (`rpmAt`/`dynoRpmAt`) para som e
  ponteiro casarem. Mudou uma, muda a outra.
- Áudio da NUI é local (`web/assets/audio/*.ogg`, gerados com ffmpeg) e não
  obedece o slider de SFX do jogo: volume em `Oficina.dyno.volume`.
- Injeção só é aceita se o veículo for do jogador (placa + citizenid).
- Não aplicar mods no veículo sem validação no server.
- Migration nova = arquivo novo em `scripts/migrations/`.
- NUI: fundo opaco só em `.app`, **nunca** em `html, body` — o `ui_page` carrega
  no start do resource e cobre o jogo mesmo com `#app hidden`. Ver
  `docs/BUGS/nui-fundo-opaco-cobre-tela.md`.

## Onde mais olhar
- `docs/_lab/f6a-oficina-painel.md`
