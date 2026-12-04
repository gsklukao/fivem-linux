# AGENTS.md — srv1_seatbelt

## O que é
- Tipo: client only (sem servidor, sem NUI). Estado local do jogador em
  `LocalPlayer.state.seatbelt`; o `srv1_hud` lê esse valor para pintar o ícone.
- Versão: 1.0.0 · instalado em
  `/opt/fivem/server-data/resources/[local]/srv1_seatbelt`
- Fonte da verdade: `$HOME/FIVEM/resources/local/srv1_seatbelt` (instalar com
  `scripts/install-local.sh srv1_seatbelt`).

## Mapa
```text
srv1_seatbelt/
├── fxmanifest.lua       dep ox_lib (keybind + notify)
├── shared/config.lua    tecla, limiar de batida, dano
└── client/main.lua      toggle, auto-off ao sair, ejecao em batida
```

## Regras locais
- O statebag é **local** (`false` no terceiro argumento): não sincroniza com
  outros clientes nem com o servidor. Quem decide cinto é o cliente.
- Não criar NUI: o ícone é do `srv1_hud`.
- Batida = perda de `Config.crash.drop` m/s dentro de `windowMs`, acima de
  `minSpeed`. Mexeu no limiar, teste freio de mão e meio-fio para não ejetar
  sem colisão.
- A ejecao tem dois caminhos: **≥ `Config.crash.windshield.minSpeed`** quebra o
  para-brisa (`SmashVehicleWindow(veh, 6)`), teleporta o ped à frente do vidro,
  aplica `SetEntityVelocity` na direção do carro + ragdoll; abaixo disso sai
  pela porta (`TaskLeaveVehicle(..., 4160)` + ragdoll). Dano é proporcional à
  velocidade e nunca mata com `lethal = false`.
- `exports('HasHarness')` existe para o `qbx_radialmenu` (patch `f4p`).

## Onde mais olhar
- `docs/_lab/f4p-hud-cinto-tela-cheia.md` — desenho, limiares e teste.
- `patches/qbx_radialmenu-f4p-cinto.patch` — troca `qbx_seatbelt` por
  `srv1_seatbelt` com `pcall`.
