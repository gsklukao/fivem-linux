# srv1_garagem

Atalho de **laboratório** para testar o `qbx_garages` antes da loja de veículos
(`qbx_vehicleshop`) existir.

Cria a linha em `player_vehicles` com `state = 1` (GARAGED) e o `garage`
informado, para o carro aparecer no menu da garagem e poder ser
retirado/guardado. **Não é loja**: não cobra, não dá chave e não substitui a
F4f de verdade.

## Comando

```
/darcarro <modelo> [garagem]
```

- admin de plantão (`/optin`) — mesma tranca do `qbx_core`;
- valida o modelo em `qbx_core:GetVehiclesByName()` (senão o `qbx_garages`
  estoura em `VEHICLES[model].price` no `calculateImpoundFee`);
- valida a garagem em `qbx_garages:GetGarages()`;
- garagem de job/gang exige o grupo (`HasPrimaryGroup`).

Exemplos:

```text
/darcarro sultan                  -> pillboxgarage (padrão)
/darcarro sultan paleto
/darcarro police police           -> garagem da PM (precisa job police)
```

## Dependências

`qbx_core`, `qbx_vehicles`, `qbx_garages` (ver `fxmanifest.lua`).

## Remover

Quando a loja de veículos entrar (F4f parte 2), este resource pode ser
desligado (`ensure` fora do `server.cfg`) sem afetar o `qbx_garages`.
