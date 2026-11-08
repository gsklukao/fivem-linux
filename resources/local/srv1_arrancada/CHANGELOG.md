# Changelog — srv1_arrancada

## 0.2.0 — 2026-11-08

- Painel NUI com imagens (SVG): visão geral com banner da pista, inscritos, chave, ranking,
  recordes, apostas (placeholder) e gestão.
- Ações de staff pelo painel: criar, abrir, fechar, parear, chamar, iniciar e cancelar.
- `/arr painel` para staff; ponte NUI com callbacks `panel` e `panelAction`.
- Assets: track-lsia, track-sandy, flag, car, trophy.

## 0.1.0 — 2026-11-08

- Estrutura inicial: evento, inscrição, chave, bateria, pontos e recordes.
- Modos `solo`, `duel` e `test`.
- Medição autoritativa no servidor (amostragem 25 ms + interpolação de largada/chegada).
- RT, ET, trap, red light, DNF e vencedor por tempo de chegada.
- Comandos de staff `/arr criar|abrir|fechar|parear|chamar|iniciar|cancelar|chave`.
- Menu do piloto com inscrição, chave, ranking e recordes.
- Migration `006-arrancada-core.sql` com 5 tabelas.
