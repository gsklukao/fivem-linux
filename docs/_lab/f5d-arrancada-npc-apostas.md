# F5d — Arrancada: NPCs e apostas (v0.3.0)

## NPCs

`client/npc.lua` + `config.npcs`. Quatro papéis por pista: bilheteria, bookie, caixa e
vistoria. Ped local (`CreatePed` não networked), congelado, invencível, com `ox_target`.

- Spawna a < 220 m do ponto e remove a > 340 m (checagem a cada 4 s).
- Posição relativa ao eixo da pista (`d`/`l`), então acompanha a calibração do mapa.
- Modelo inválido → log e ignora.
- Bilheteria reaproveita o menu `/arr`; bookie e caixa usam callbacks do servidor.

## Apostas (escrow)

Migration `007-arrancada-bets.sql`, tabela `srv1_drag_bets`.

Fluxo:

1. Bookie lê `betState` (bateria 1x1 aberta, pools, minha aposta).
2. Jogador escolhe faixa e valor (100–10.000).
3. Servidor valida (evento, bateria, faixa, limites, piloto, aposta única) e **remove o cash**.
4. No verde as apostas fecham; no resultado, `Bets.settle` paga
   `valor × 2,00 × (1 − 0,10)` para a faixa vencedora.
5. Cancelou/empate → `Bets.refund`. Sem adversário → não abre.
6. Quem estava offline fica com status `claim` e recebe no NPC caixa.

Status: `pending`, `won`, `lost`, `claim`, `paid`, `refunded`. A liquidação só altera
`pending` (idempotência por linha).

## Painel

Aba **Apostas**: pool por faixa, contagem, taxa e extrato com status/retorno.

## Estado

- `luac -p` e `node --check` OK.
- Instalado; **restart pendente**.
- Ainda sem teste em jogo (precisa de 2 pilotos + NPCs + pista calibrada).

## Próximo

- Dupla (equipe e dupla eliminação) e campeonato por etapas.
- Semáforo gráfico e painel no monitor do MLO.
