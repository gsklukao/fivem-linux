# Índice da memória — leia isto antes de refatorar

Ordem: o código manda; este índice só aponta. Divergiu → corrige o índice.

## Entrada
- `README.md` — stack, o que está no ar, portas, fases.
- `docs/COMO-COMECAR.md` — porta de entrada: pré-requisitos, mapa e caminho mínimo.
- `docs/01-instalacao.md` — F1 consolidada, em ordem de execução.
- `docs/03-wan-f3.md` — F3: decidir/liberar WAN (DDNS, portas, CGNAT, DMZ) + `scripts/wan-check`.
- `docs/VALIDACAO.md` — testes que só quem está no jogo pode confirmar.
- `CONTRIBUTING.md` · `SECURITY.md` — como contribuir e como reportar falha.

## Estado e fases
- `docs/GUIA-RECURSOS.md` — lista dos resources no ar + como testar cada um no jogo.
- `docs/_lab/pipeline-fases.md` — F0…F4, gates e definição de pronto.
- `docs/SEGREDOS.md` — política de segredo/convar e checklist antes do push (repo público).
- `docs/_lab/f0-baseline.md` · `f1-install.md` · `f2-txadmin.md` · `f2b-artifact-38055.md`
- `docs/_lab/f4-qbox-mariadb.md` · `f4b-aparencia.md` · `f4c-documentos.md` · `f4d-police.md` · `f4e-banco.md` · `f4f-garagens.md` · `f4g-casas-e-spawn.md` · `f4h-hud-radial.md` · `f4i-medical.md` · `f4j-celular.md` · `f4j2-instagram.md` · `f4j3-auditoria-celular.md` · `f4j4-whatsapp.md` · `f4l-qadmin.md` · `f4l1-grupos-staff.md` · `f4m-ambulancejob.md` · `f4n-morte-cemiterio.md` · `f4o-tela-de-morte.md` · `f4p-hud-cinto-tela-cheia.md` · `f4q-ui-exclusiva-e-radio.md` · `f4r-arremesso-e-sons.md`
- `docs/_lab/f5-arrancada-maps.md` · `f5b-arrancada-core.md` · `f5c-arrancada-painel.md` · `f5d-arrancada-npc-apostas.md` · `f5e-arrancada-campeonato.md` · `f5f-arrancada-dupla.md` · `f5g-arrancada-semaforo-posto.md` · `f5h-arrancada-validacao-servidor.md` · `f5i-arrancada-diagnostico.md` · `f5j-arrancada-entrega.md` · `f5k-arrancada-telemetria.md` · `f5l-arrancada-mapa-calibracao.md` · `f5m-racewars-mapa.md` · `f5n-arrancada-npcs.md` · `f5o-dragclean.md` · `f5p-dragclean-interacao.md` · `f6a-oficina-painel.md` · `f6b-oficina-build.md` · `f6c-oficina-pecas.md` · `f6d-oficina-reputacao.md` · `f6e-oficina-mercado.md` · `f6f-oficina-aposta-carro.md` · `f6g-oficina-economia.md` · `f6h-oficina-qa.md` · `f6i-oficina-classes-tune.md` · `f6j-oficina-dyno.md` · `f6k-oficina-box.md` · `f6l-oficina-showroom.md` · `f6m-oficina-estoque.md` · `f6n-oficina-progressao.md` · `f6o-oficina-ofertas.md` · `f6p-oficina-sala-dono.md` · `f6q-oficina-workshop.md`
- `docs/AUDITORIA/2026-11-auditoria-base.md` — auditoria estática da base inteira (achados A-01…A-10).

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
