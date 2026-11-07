# F4p — HUD compacto, cinto e tela de morte em tela cheia

**Status:** ✅ no ar (restart 07/11/2026 17:07, selftest 74/74; falta teste visual no jogo)
**Data:** 07/11/2026
**Recursos:** `srv1_hud` (v1.1.0), `srv1_deathscreen` (v1.1.0), `srv1_seatbelt` (novo)
**Patch:** `patches/qbx_radialmenu-f4p-cinto.patch` · `patches/qbx_medical-f4p-sem-barra-iml.patch`

---

## 1. HUD (`srv1_hud`)

- **Cluster inferior direito** `[ponteiro do carro] [vitais]`; o minimapa
  continua no canto inferior esquerdo.
- **Vitais discretos:** 4 cartões de 46 px (ícone + valor + barra de 2 px):
  vida, colete, fome e sede. Sem nomes escritos; o rótulo fica no `title`.
- **Velocímetro com ponteiro:** arco de 180° (fundo de escala `Config.Vehicle.maxSpeed`,
  padrão 240 km/h), agulha girada por JS, ponteiro e arco no acento do tema.
  Marcha, combustível e motor ficam compactos ao lado.
- **Cinto:** ícone pequeno ao lado da marcha (`is-on` = acento, `is-off` = cinza).
  Lê `LocalPlayer.state.seatbelt`.
- **Voz:** só as barras animadas; o texto `NORMAL/GRITANDO/SUSSURRO` saiu
  (`Config.Voice.labels` e `label` do payload foram removidos).
- **Dinheiro nativo:** `HideHudComponentThisFrame(3/4/13)` a cada frame em
  `client/main.lua`; o saldo continua no inventário/banco.
- **Menu:** fecha sozinho quando o HUD fica oculto (morte/pause) e ganhou o
  export `closeMenu` para a tela de morte.

## 2. Cinto (`srv1_seatbelt`)

- `B` (ou `/cinto`) alterna `LocalPlayer.state.seatbelt` — só dentro do carro.
- Saiu do veículo, o cinto cai sozinho (500 ms).
- **Sem cinto:** perda de ≥ 6 m/s em 100 ms acima de 10 m/s = batida. O ped é
  ejetado (`TaskLeaveVehicle` flag 4160), entra em ragdoll e leva 5–20 de dano.
- `exports('HasHarness', function() return false end)` atende o
  `qbx_radialmenu`; o patch troca a chamada de `qbx_seatbelt` para
  `srv1_seatbelt` com `pcall` e cria `srv1_seatbelt` no `server.cfg`.

## 3. Tela de morte (`srv1_deathscreen`)

- **Tela cheia:** o card central virou uma cena de viewport inteira
  (`grid` topo / centro / IML / ações), com véu, vinheta e scanlines.
- **Batida no centro:** ECG grande (150 px de traço correndo) + brilho radial
  pulsando em ~1,6 s (lub-dub). No estado `DEAD` o ritmo desacelera.
- **IML:** seção `transport` aparece só no estado `DEAD`: van com sirene
  piscando atravessa a faixa, estrada rolando e rótulo
  `TRANSPORTANDO PARA O IML`.
- **Fecha NUI do fundo** em `blockAll`: `srv1_hud:closeMenu`; menus do
  `ox_lib` (contexto, menu, alerta, input e radial — chamados por `lib.*`, que
  caem nos exports do ox_lib e fecham a NUI dele); evento
  `radialmenu:client:deadradial` do qbx e `lib.hideTextUI()` a cada guarda
  (o `qbx_medical` reexibe o "segure E"). npwd, ox_inventory e ox_target já
  eram tratados. A barra "IML transportando" do `qbx_medical` é desligada pelo
  patch `f4p` (a cena tem animação própria).

## 4. Arquivos

```text
resources/local/srv1_hud/          client/main.lua, client/menu.lua,
                                   client/vehicle.lua, client/voice.lua,
                                   shared/config.lua, html/*
resources/local/srv1_seatbelt/     fxmanifest.lua, shared/config.lua,
                                   client/main.lua
resources/local/srv1_deathscreen/  client/main.lua, shared/config.lua, html/*
patches/qbx_radialmenu-f4p-cinto.patch
```

## 5. Teste em jogo

> Boot de 07/11/2026 17:07: `srv1_hud`, `srv1_seatbelt`, `srv1_deathscreen`,
> `qbx_medical` e `qbx_radialmenu` subiram sem erro e o selftest fechou
> **74/74**. Falta o roteiro abaixo.

1. Entrar no carro: cluster aparece no canto inferior direito; acelerar e
   conferir o ponteiro e o arco acompanhando a velocidade.
2. `B`: ícone do cinto acende e notifica; `B` de novo apaga.
3. Bater de frente acima de ~40 km/h sem cinto: ped arremessado + dano.
4. Abrir o menu `I` e morrer: menu fecha junto com a tela cheia.
5. Morrer e esperar o IML: van atravessa a faixa e o relógio de 10 s corre.
6. Conferir que o dinheiro nativo não aparece mais no canto da tela.

## 6. Limites conhecidos

- Ajuste fino do ponteiro/batida depende do teste visual: as medidas usam
  `clamp()` e viewport, não há navegador no host para pré-visualizar.
- A ejecao usa a janela de 100 ms; batidas laterais muito suaves podem não
  passar do limiar (`Config.crash.drop`).
