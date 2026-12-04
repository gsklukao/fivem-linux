# AGENTS.md — srv1_noradio

## O que é
- Tipo: client only (sem servidor, sem NUI, sem statebag). Bloqueia o **rádio de
  música** do veículo: frontend/roda, troca de estação e áudio.
- Versão: 1.0.0 · instalado em
  `/opt/fivem/server-data/resources/[local]/srv1_noradio`
- Fonte da verdade: `$HOME/FIVEM/resources/local/srv1_noradio` (instalar com
  `scripts/install-local.sh srv1_noradio`).

## Mapa
```text
srv1_noradio/
├── fxmanifest.lua       dep pma-voice (só garante ordem; não chama export)
└── client/main.lua      SetFrontendRadioActive + loop no veículo
```

## Regras locais
- **Não** tocar em `pma-voice`: rádio de voz (frequência, `+radiotalk`) é outro
  sistema. Aqui só entra o rádio de música do GTA.
- O GTA religa o rádio ao entrar no carro e ao trocar de assento: por isso o
  `SetVehicleRadioEnabled`/`SetVehRadioStation('OFF')` rodam em loop enquanto
  `cache.vehicle` existir (custo: `Wait(0)` só dentro do veículo).
- Controles bloqueados: 81 (próxima), 82 (anterior), 85 (roda de rádio).
- `SetFrontendRadioActive(false)` é global e fecha a roda de rádio também a pé.

## Como testar
1. Entrar em qualquer carro → nenhuma estação toca e a roda de rádio não abre.
2. Apertar `,` / `.` / `Q` no carro → nada muda.
3. `pma-voice`: continuar falando no rádio de voz (frequência) normalmente.
