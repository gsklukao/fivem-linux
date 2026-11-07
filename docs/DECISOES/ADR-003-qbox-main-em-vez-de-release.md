# ADR-003 — Qbox sem release: usar `main` quando o release está velho

- Data: 2026-11-01
- Status: aceita
- Contexto: `qbx_properties` não tem release (só `main`, `0.0.1` alpha) e o
  release do `qbx_radialmenu` (`v0.1.0`) é de antes do refactor de
  locale/lib — com o `qbx_core` 1.24.1 ele estoura no load
  (`@qbx_core/modules/utils.lua:10: nil`). Fixar em release antigo não é
  "mais estável": é código incompatível.
- Decisão: instalar `main` (commit do dia, zip arquivado em
  `/opt/fivem/packages` com SHA-256 em `SHA256SUMS`) sempre que o release
  estiver defasado do core, e registrar o commit/data no doc da fase. Quem
  paga o preço é o patch local — que fica versionado em `patches/`.
- Consequência: os resources acompanham o core e sobem limpos; em troca,
  atualizar exige reaplicar os patches e reconferir o diff (não é
  `git pull` cego). Também vale para `qbx_apartments` (arquivado): não
  instalar, mesmo sendo "oficial".
- Onde: `server.cfg` (`ensure qbx_spawn/qbx_properties/qbx_hud/qbx_radialmenu`),
  `docs/_lab/f4g-casas-e-spawn.md`, `docs/_lab/f4h-hud-radial.md`,
  `docs/BUGS/qbx_radialmenu-release-antigo.md`
