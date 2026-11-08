# F6d — Oficina: reputação de piloto e carro (v0.4.0)

## O que foi feito

- `srv1_driver_stats`: corridas, vitórias, recordes, melhor ET.
- `srv1_car_stats`: as mesmas métricas por placa + número de donos.
- `srv1_car_history`: vitórias e recordes do carro.
- Score = `corridas + 10×vitórias + 25×recordes`; faixas em `config.reputation`
  (Novato/Piloto/Veterano/Lenda).
- Painel: cards de reputação do piloto e do carro + histórico.
- Export `addResult(placa, citizenid, venceu, et, veiculo)`.
- Integração: a arrancada chama `addWear` sempre e `addResult` em corrida válida (exceto
  test & tune).

## Regra

- Solo conta corrida, mas não vitória.
- 1×1 e dupla contam vitória para a faixa vencedora.
- Red light/DNF não entram no ET nem na reputação.
- O recorde é detectado comparando o ET com o melhor anterior do piloto e do carro.

## Verificação

- Boot v0.4.0 / arrancada v0.9.2, `[SELFTEST] 98/98 ok` (inclui exports e 3 tabelas novas).
- `luac -p` e `node --check` OK.
- Screenshot atualizado: `docs/img/panel-oficina.png`.

## Limitações

- Sem mercado de carros ainda (reputação já está pronta para exibir histórico de donos).
- Sem economia de oficina (dono/caixa/funcionários).
- Sem aposta de carro.

## Próximo

Mercado de carros (anúncio, compra, transferência, donos) e depois aposta de carro.
