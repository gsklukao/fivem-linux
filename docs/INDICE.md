# Índice da memória — leia isto antes de refatorar

Ordem: o código manda; este índice só aponta. Divergiu → corrige o índice.

## Estado e fases
- `README.md` — stack, o que está no ar, portas, fases.
- `docs/_lab/pipeline-fases.md` — F0…F4, gates e definição de pronto.
- `docs/_lab/f0-baseline.md` · `f1-install.md` · `f2-txadmin.md` · `f2b-artifact-38055.md`
- `docs/_lab/f4-qbox-mariadb.md` · `f4b-aparencia.md` · `f4c-documentos.md` · `f4d-police.md` · `f4e-banco.md` · `f4f-garagens.md` · `f4g-casas-e-spawn.md` · `f4h-hud-radial.md` · `f4i-medical.md` · `f4j-celular.md`

## Regras de arquitetura
- `docs/_lab/regra-cliente-servidor.md` — o que roda no cliente e o que o servidor decide.
- `docs/_lab/pontos-interacao-3d.md` — alvos/pontos 3D.
- `vault/03 - Decisoes/ADR-001 - Cliente x servidor.md`, `ADR-002 - Gate das fases.md`

## Ferramentas de desenvolvimento
- `docs/_lab/a1-rag-e-ollama.md` — RAG local (`fivemkb`) + Ollama (`localai`), custo de token.
- `compactor` — reduz log antes de virar decisão.

## Decisões e bugs (append-only)
- `docs/DECISOES/` — uma ADR curta por decisão tomada.
- `docs/BUGS/` — um arquivo por bug real: sintoma, causa, correção, como evitar.

## Referência longa (só a nota apontada)
- `vault/00 - Inicio.md`, `01 - Roadmap.md`, `02 - Backlog.md`
- `vault/04 - Documentacao/` — regras de jogo (RG/CNH, banco, casas, veículos, armas).
- `vault/05 - Referencias/` — links e material externo.
