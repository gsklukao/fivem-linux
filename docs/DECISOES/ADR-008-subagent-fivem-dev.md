# ADR-008 — Subagent `fivem-dev` (dev de resource)

- Data: 2026-11-07
- Status: aceita
- Contexto: delegar implementação de resource (lua/js, fxmanifest, SQL,
  patch de terceiro) sem repetir as regras de `AGENTS.md` em cada prompt, e
  sem dar ao filho acesso à instalação real (`/opt/fivem`, `/etc`).
- Decisão: agente de projeto em `.opencode/agents/fivem-dev.md`, modo
  `subagent`, sem `model` (herda o da sessão pai). Permissões: nega
  `subagent` e `external_directory`/`edit` fora do repo; `shell` com `ask` em
  `rm`, `systemctl`, `git push`; `nft` negado; `webfetch` em `ask`; só as
  skills `fivem-rag` e `ollama-local` liberadas. Prompt exige `kb_answer`
  antes de código, diff mínimo, validação de sintaxe e limite de 24 steps.
- Consequência: trabalho de código roda em contexto limpo e isolado; o pai
  recebe só o resumo. Custo: toda regra nova de estilo precisa entrar no
  arquivo do agente (ou ele herda `AGENTS.md` do repo, que já é carregado).
- Onde: `.opencode/agents/fivem-dev.md`.
