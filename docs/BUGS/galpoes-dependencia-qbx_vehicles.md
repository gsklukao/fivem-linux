# `srv1_galpoes` não sobe onde `qbx_vehicles` não está instalado

- Data: 2026-11-08
- Fase/resource: f4f / srv1_galpoes
- Sintoma:
  ```
  Could not find dependency qbx_vehicles for resource srv1_galpoes.
  Error: Couldn't start resource srv1_galpoes.
  ```
  O resource não inicia e as garagens dos galpões não são registradas.
- Causa: o `fxmanifest.lua` declarava `qbx_vehicles` em `dependencies`, mas
  nenhum arquivo do resource usa esse export — o registro das garagens é via
  `exports.qbx_garages:RegisterGarage` (`server/main.lua:118`) e o veículo sai
  pela própria garagem. Declaração morta, herdada do `srv1_garagem`.
- Correção: removida a linha `'qbx_vehicles',` de
  `resources/local/srv1_galpoes/fxmanifest.lua`. Deploy com
  `scripts/install-local.sh srv1_galpoes` + `fivem restart -y`.
- Evitar: `dependencies` só com o que o resource chama de fato. `qbx_vehicles`
  continua obrigatório no servidor por causa de `qbx_vehicleshop`
  (`exports.qbx_vehicles:CreatePlayerVehicle` na compra) e de `qbx_garages`
  upstream — só não é dependência do `srv1_galpoes`.
