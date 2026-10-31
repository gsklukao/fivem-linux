# 00 — Início (mapa do projeto)

Servidor FiveM/Qbox. Este vault é onde as ideias ficam **organizadas**
antes de virarem fase. Regra: ideia solta entra no [[02 - Backlog]] com um ID;
quando amadurece, ganha uma nota em `04 - Documentacao/`; quando entra em
desenvolvimento, vira fase no [[01 - Roadmap]] com o gate.

## Atalhos

| O que | Onde |
|---|---|
| O que está sendo feito agora | [[01 - Roadmap]] |
| Ideias soltas (não perder nenhuma) | [[02 - Backlog]] |
| Decisões que não se discute mais | `03 - Decisoes/` |
| Como cada documento funciona | `04 - Documentacao/` |
| Repos, comandos, links | `05 - Referencias/` |

## Estado atual (31/10/2026)

- Servidor Qbox **no ar**, 32 slots, LAN-only, txAdmin em `:40120`.
- **F4** fechada (spawn, inventário, celular).
- **F4b** fechada (aparência/roupas).
- **F4c** implementada e aceita no teste (RG/CNH na prefeitura).
- **F4c.1** em andamento: RG só ao nascer + CNH com categoria unificada.

## Regras do projeto

1. **Cliente x servidor**: o servidor é a fonte de verdade — [[ADR-001 - Cliente x servidor]].
2. **Uma fase por vez, com gate** — [[ADR-002 - Gate das fases]].
3. Nada exposto na WAN sem aprovação.
4. Tudo versionado em Git (`$HOME/FIVEM`), commit por mudança.
5. Recurso novo nosso = pasta em `resources/local/` com crédito e licença.

## Como abrir este vault no Obsidian

O vault é uma pasta de markdown: `Open folder as vault` → `$HOME/FIVEM/vault`
(ou copie/sincronize para o seu PC). Os links `[[assim]]` funcionam no Obsidian.
