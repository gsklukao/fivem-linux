# ADR-002 - Gate das fases

**Status:** Aceito  
**Data:** 31/10/2026  
**Contexto:** `docs/_lab/pipeline-fases.md`

## Decisão

**Uma fase por vez.** Nenhuma fase nova começa sem o **OK do jogador** na anterior.

Todo avanço segue: **implementar → boot limpo → teste automático → teste do jogador → OK + commit**.

## Portões

| # | Portão | Quem | Como |
|---|---|---|---|
| 1 | Implementar | Agente | Recurso com SHA-256, `ensure` correto, migração, patch documentado |
| 2 | Boot limpo | Agente | `fivem restart -y` sem `SCRIPT ERROR`/`Access denied` crítico |
| 3 | Teste automático | Agente | `./scripts/fase-check.sh <fase>` → `srv1_selftest` 50/50, banco OK |
| 4 | Teste do jogador | Jogador | Checklist da fase no jogo |
| 5 | OK + commit | Jogador + Agente | `git commit -m "feat(f4x): ... aceito no teste"` e só então próxima fase |

## Regras

- Se falhar no portão 4 → volta ao 1 com erro reproduzido e registrado em `docs/_lab/f4x-*.md`.
- Erros corrigidos viram **commits** (versionamento).
- Estado aceito = ponto de retorno (`git revert` seguro).
- O `srv1_selftest` é a fonte de verdade do portão 3.

## Consequências

- Evita "big bang", facilita correção, mantém documentação viva e garante que o que foi testado é exatamente o que está commitado.
