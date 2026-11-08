# F6f — Aposta de carro (pink slip) (v0.6.0 / arrancada v0.9.3)

## O que foi feito

- Tabela `srv1_car_wagers` (migration 015), uma por bateria.
- Menu `/arr`: em bateria 1x1, cada piloto vê **"Apostar o carro"**. Os dois precisam aceitar
  (confirmação explícita); quando o segundo aceita, a aposta fecha.
- No verde a aposta trava (não dá para aceitar depois).
- No resultado, o carro do perdedor é transferido para o vencedor via
  `srv1_oficina:transferCar`:
  - troca `player_vehicles.citizenid`;
  - move o build;
  - incrementa `owners` e registra `transfer` no histórico.
- Aborto/cancelamento marca a aposta como `canceled` e não transfere nada.
- Se a transferência falhar (carro anunciado, por exemplo), marca `failed` e avisa o vencedor.

## Regras

- Só 1x1 (precisa de adversário).
- Cada piloto só aposta o carro que está na bateria (placa da inscrição).
- Não pode apostar carro anunciado no mercado.
- Não há dinheiro na aposta: é carro por carro.

## Verificação

- Boot limpo: oficina v0.6.0, arrancada v0.9.3, `[SELFTEST] 101/101 ok`.
- `luac -p` e `node --check` OK.
- Sem jogador online, o fluxo real de aceite/transferência ainda não rodou.

## Limitações

- Não há "melhor de 3" nem aposta de carro em dupla/campeonato.
- Sem garantia de que o carro não está na garagem de outro (transferência só troca o dono).
- Sem taxa nem testemunha de staff.

## Próximo

Economia da oficina (dono/caixa/funcionários) e QA final do vertical.
