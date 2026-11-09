# ADR-006 — RaceWars: streaming local em vez de converter XML em ymap

- Data: 2026-11-08
- Status: aceita
- Contexto: o mapa do RaceWars chega como XML do Map Editor (959 props,
  231 peds, 58 veículos). As opções eram (a) converter para `.ymap` com
  CodeWalker, (b) usar um resource de Map Editor em runtime, (c) gerar configs
  e criar as entidades no cliente por proximidade.
- Decisão: **(c)**. `scripts/gen-racewars.py` extrai props/peds/carros para Lua;
  `client/map.lua` cria entidades locais (`isNetwork=false`) dentro de 400 m e
  as apaga acima de 460 m. Peds e veículos entram no mesmo pipeline.
- Consequência: o mapa não depende de ferramenta Windows nem de `.ymap`
  binário; peds/carros do show aparecem e podem ser editados no painel. Em
  troca: (1) não há LOD/oclusão de mapa, é uma arena de evento; (2) o pico é
  ~1.248 entidades locais por cliente; (3) o XML original continua sendo a
  fonte (regerar com o script).
- Onde: `resources/local/srv1_racewars`, `scripts/gen-racewars.py`,
  `docs/_lab/f5m-racewars-mapa.md`.
