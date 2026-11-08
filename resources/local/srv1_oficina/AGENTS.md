# AGENTS.md — srv1_oficina

## O que é
- Tipo: client + server, Qbox, com NUI. Versão: 0.5.0.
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
└── web/                painel (oficina + mercado)
└── web/                painel (HTML/CSS/JS/canvas)
```

## Regras locais
- Serve para orientar: potência/peso são estimativa de config, não telemetria real.
- Injeção só é aceita se o veículo for do jogador (placa + citizenid).
- Não aplicar mods no veículo sem validação no server.
- Migration nova = arquivo novo em `scripts/migrations/`.

## Onde mais olhar
- `docs/_lab/f6a-oficina-painel.md`
