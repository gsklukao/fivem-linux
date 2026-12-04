# srv1_galpoes — galpões compráveis

Galpões espalhados no mapa (LSIA, Sandy, Grapeseed, Paleto, Elysian, La Mesa,
Cypress, Mirror Park, Vespucci, Harmony). Cada um é uma garagem privada
registrada no `qbx_garages` em tempo de execução.

- Tabela própria `srv1_galpoes` (migração 025), sem tocar em `qbx_properties`.
- Compra no target da porta: `Pay.charge` debita **dinheiro na mão e completa no
  banco** (nunca exige item/cartão).
- Dono gerencia: renomear, chaveiros (jogador próximo ou citizenid), transferir,
  vender ao estado (60% de volta; carros guardados voltam para a pillbox).
- Limite de 3 galpões por jogador (`Galpoes.maxPerPlayer`).

Comandos: nenhum. Tudo pelo target da porta + blip.
