# AGENTS.md — srv1_arrancada

## O que é
- Tipo: client + server (Qbox), com NUI (painel). Versão: 0.9.0.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada`.
- Depende de `srv1_arrancada_maps` (geometria da pista) e `oxmysql`.

## Mapa
```text
srv1_arrancada/
├── config.lua            modos, árvore, timing, pontos, permissão
├── server/db.lua         SQL (oxmysql); nenhuma regra de negócio
├── server/timing.lua     amostragem + interpolação (autoridade do tempo)
├── server/bets.lua       escrow, liquidação e caixa
├── server/bracket.lua    pareamento
├── server/double.lua     dupla eliminação (WB/LB + final com reset)
├── server/main.lua       ciclo do evento, comandos, callbacks (inclui análise)
├── client/main.lua       menu /arr, árvore visual, teleporte
├── client/panel.lua      ponte NUI (load/action/close)
├── client/npc.lua        NPCs locais (bilheteria, bookie, caixa, vistoria)
├── client/control.lua    posto (mesa + monitor) que abre o painel
└── web/                  painel NUI (index, style, app, assets/svg)
```

## Regras locais
- Tempo, vencedor, pontos e recorde são decididos no server; o client só desenha.
- Não confiar em RT/ET enviado pelo cliente.
- Toda escrita de dinheiro/ponto em transação SQL (quando entrarem apostas).
- Migration nova = arquivo novo em `scripts/migrations/`; nunca editar migration aplicada.
- Ao fechar mudança: subir `version` no fxmanifest e no CHANGELOG.
- Teste offline do motor de chave: `lua tests/double_spec.lua`.
- Teste de carga do client: `lua tests/client_load_spec.lua`.
- Teste de runtime do client: `lua tests/client_runtime_spec.lua`.

## Onde mais olhar
- `docs/_lab/f5b-arrancada-core.md`
- `docs/_fontes/arrancada-prompt-deepseek.md` (spec completa)
