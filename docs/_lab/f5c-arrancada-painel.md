# F5c — Arrancada: painel NUI (v0.2.0)

## O que foi feito

Painel NUI em `web/` (HTML/CSS/JS vanilla, sem build) com imagens SVG próprias:

- **Visão geral**: banner da pista (LSIA 1/4 ou Sandy 1/8), distância, inscritos, baterias,
  recorde, próxima bateria e top 3.
- **Inscritos**, **Chave** (rodadas em colunas, vencedor destacado, ET por faixa), **Ranking**,
  **Recordes**, **Apostas** (placeholder) e **Gestão**.
- **Gestão**: criar evento (pista/modo/classe), abrir/fechar inscrições, sortear chave, chamar
  par, iniciar e cancelar bateria. Botões desabilitam conforme o estado.
- Imagens: `track-lsia.svg`, `track-sandy.svg`, `flag.svg`, `car.svg`, `trophy.svg`.

## Integração

- `/arr painel` (staff) → `srv1_arrancada:panel` → NUI.
- Callbacks: `srv1_arrancada:panel` (snapshot) e `panelAction` (ações).
- Ações reutilizam os comandos existentes; o painel só dispara e mostra o resultado.
- NUI não decide nada: permissão, estado e efeito são checados no servidor.

## Prévia

Screenshots em `docs/img/panel-*.png` (dashboard, staff, bracket, ranking), geradas com
Chromium headless e dados de exemplo (`?mock=1`).

## Estado

- `luac -p` e `node --check` OK.
- Resource instalado; **restart pendente** (modo txAdmin monitor).
- Ainda não aberto em jogo.

## Próximo

- Semáforo gráfico na NUI.
- Abrir o painel pelo monitor do MLO.
- NPC de bilheteria/vistoria/aposta e apostas com escrow.
