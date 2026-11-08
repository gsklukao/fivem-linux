# F6p — Oficina: sala do dono (v0.15.0)

## O que foi feito

- `client/office.lua`: área do dono em cada oficina com mesa, monitor, cadeira e barreira.
- Quem **não é dono** vê uma barreira no acesso (props locais, controle de RP).
- Dono vê o alvo **"Painel do dono"** no monitor.
- `srv1_oficina:shopStatus` permite ao cliente saber se é dono (cache por sessão).

## Verificação

- Boot v0.15.0 limpo; `[SELFTEST] 105/105 ok`.
- `luac -p` e `node --check` OK; `oficina_load_spec` carrega o novo client.
- Sem jogador online, a barreira/alvo ainda não rodaram em jogo.

## Limitações

- **Não é um MLO/interior de verdade**: é uma área privada com props. Um cômodo fechado exige
  arte/MLO.
- Cache de dono não invalida na hora; pode ficar até 5 min desatualizado após vender a oficina.
- Sem porta física com fechadura; a barreira é local e pode ser contornada por cheat.

## Próximo

Mercado de peças entre jogadores (B2B) e QA final.
