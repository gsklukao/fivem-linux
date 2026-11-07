# ADR-007 — HUD no canto inferior direito, cinto próprio e morte em tela cheia

- Data: 2026-11-07
- Status: aceita
- Contexto: o `srv1_hud` nasceu com os vitais em 2x2 acima do minimapa e o
  veículo num painel solto; o jogador pediu leitura mais discreta, velocímetro
  com ponteiro, estado do cinto, sem texto de modo de voz e sem dinheiro
  nativo. A tela de morte ainda era um card central e o IML não tinha
  animação. Não existia resource de cinto (o `qbx_radialmenu` chamava um
  `qbx_seatbelt` inexistente).
- Decisão: agrupar `[velocímetro] [vitais]` no canto inferior direito
  (minimapa segue à esquerda), com 4 vitais compactos e ponteiro movido por
  JS/`maxSpeed`; criar o `srv1_seatbelt` (statebag local `seatbelt`, tecla B,
  ejecao em batida) e ler esse statebag no HUD; remover o texto de voz e
  esconder o dinheiro nativo com `HideHudComponentThisFrame(3/4/13)`; virar a
  tela de morte em cena full-screen com ECG central e uma animação de van do
  IML no estado `DEAD`; fechar no `blockAll` o menu do HUD e os menus do
  ox_lib.
- Consequência: HUD mais limpa e sem duplicar o dinheiro do inventário; o
  cinto passa a ter dono claro (`srv1_seatbelt`) e o radial deixa de estourar
  export. Em troca, o layout precisa de teste visual in-game (não há navegador
  no host) e o `qbx_radialmenu` recebeu patch.
- Onde: `resources/local/srv1_hud/`, `resources/local/srv1_seatbelt/`,
  `resources/local/srv1_deathscreen/`,
  `patches/qbx_radialmenu-f4p-cinto.patch`,
  `patches/qbx_medical-f4p-sem-barra-iml.patch`,
  `docs/_lab/f4p-hud-cinto-tela-cheia.md`.
