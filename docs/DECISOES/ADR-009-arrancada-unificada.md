# ADR-009 — arrancada unificada (pistas + mapa do evento no mesmo resource)

- Data: 2026-11-08
- Status: aceita

## Contexto

A arrancada dependia de três resources: `srv1_arrancada` (evento/tempo),
`srv1_arrancada_maps` (pistas, props, calibração) e `srv1_racewars` (mapa do
evento + painel admin próprio). Isso significava vários `ensure`, dois ACEs
(`srv1.arrancada` e `racewars.admin`), dois painéis NUI e três lugares para
procurar quando algo sumia.

## Decisão

Tudo vive em `srv1_arrancada`:

- Pistas/calibração/geometry: `config/tracks.lua`, `shared/geometry.lua`,
  `server/maps.lua` (`SaveTrackCalibration`), `client/{calibration,builder,blips,markers}.lua`.
- Mapa do evento (props, peds, veículos, blips, textos): `config/racewars_*.lua`,
  `client/racewars_*.lua`, `server/racewars_*.lua`, estado em `data/racewars.json`.
- Painel único (`/arr`), com o editor completo em `web/map/` carregado num iframe
  da mesma NUI. As mensagens do RaceWars (`action`) são encaminhadas ao iframe
  pelo app do painel; os callbacks NUI do editor usam o prefixo `racewars:`.
- Um ACE: `srv1.arrancada` (o `admin` continua valendo no servidor).

As pastas antigas foram movidas para `resources/_archive/` e os `ensure` foram
removidos do `server.cfg`.

## Consequências

- Um restart, um log (`[srv1_arrancada]`) e uma permissão para tudo.
- O editor de mapa fica visualmente dentro do painel, mas isolado num iframe:
  mudanças de layout de um lado não quebram o outro.
- Callback NUI genérico (`close`, `ready`) não pode voltar a ser registrado em
  dois arquivos: o editor usa `racewars:*`.
- Migrações novas continuam separadas (`023` dyno real, `024` aposta cash/banco,
  `025` galpões, `026` taxa/premiação).
