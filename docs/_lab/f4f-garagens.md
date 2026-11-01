# F4f — Garagens (parte 1: `qbx_garages`)

**Status:** 🔨 Em andamento (garagem, loja e chaves instaladas; falta o teste do jogador do ciclo completo)
**Data:** 01/11/2026
**Recurso:** `qbx_garages` **1.1.4** (`Qbox-project/qbx_garages`, release de 11/11/2024)
**SHA-256:** `c4f57ee7b41792d793a8fc4bcaaae8b7177890f1428d58c2c6236cd32780fb52`
**Pacote:** `/opt/fivem/packages/qbx_garages-v1.1.4.zip`
**Destino:** `/opt/fivem/server-data/resources/[qbox]/qbx_garages/`

> Partes 1-3: **guardar/retirar**, **loja** (`qbx_vehicleshop`) e **chaves**
> (`qbx_vehiclekeys`). Instaladas em 01/11/2026; falta o teste do jogador do
> ciclo comprar → retirar → guardar → trancar/destrancar.

---

## 1. Por que o `qbx_garages` e não o `qb-garages`

O `qb-garages` (qb-core) tem "tipos de garagem" fixos no `shared/garages.lua` e
mistura UI com backend. O `qbx_garages`:

- separa **backend** (server) de **UI opcional** (`enableClient`);
- expõe API (`GetGarages`, `RegisterGarage`, `SetVehicleGarage`,
  `SetVehicleDepotPrice`) para outros resources;
- aceita **vários pontos de acesso** por garagem, cada um com blip/spawn/drop
  próprios;
- tem controle de acesso por job/gang, filtro por tipo de veículo (carro/aviação/barco)
  e por estado (OUT/GARAGED/IMPOUNDED);
- já vem com `pt-br.json` traduzido.

## 2. Dependências e banco

| Dependência | Exigido | Instalado |
|---|---|---|
| `qbx_core` | ≥ 1.19.0 | **1.24.1** ✅ |
| `qbx_vehicles` | ≥ 1.3.1 | **1.4.2** ✅ |
| `ox_lib` | — | 3.41.0 ✅ |
| `oxmysql` | — | 2.14.3 ✅ |

Os `assert(lib.checkDependency(...))` ficam em `qbx_garages/server/main.lua` —
por isso o `ensure qbx_garages` vem **depois** de `qbx_vehicles` no `server.cfg`.

**Banco:** nenhuma migração. A tabela `player_vehicles` já nasceu com tudo que
o `qbx_garages` usa:

| Coluna | Uso |
|---|---|
| `garage` | nome da garagem onde o veículo está |
| `state` | `0 = OUT`, `1 = GARAGED`, `2 = IMPOUNDED` |
| `depotprice` | taxa de retirada no pátio (calculada na saída) |

O `srv1_selftest` agora confere essas três colunas (§8).

## 3. Configuração alterada

`qbx_garages/config/server.lua`:

```lua
doorsLocked = true, -- voltou ao padrao: qbx_vehiclekeys instalado (parte 3)
```

Histórico: na parte 1 ficou `false` porque, sem chave, o carro saía trancado
(`SetVehicleDoorsLocked(veh, 2)`) e inutilizável. Com o `qbx_vehiclekeys`
instalado, a garagem entrega a chave via `vehiclekeys:client:SetOwner` e o
trancamento volta a fazer sentido.

Resto do config ficou no padrão: 28 garagens, blips automáticos nos pontos
públicos (15 estacionamentos, 3 hangares, 3 docas, 3 pátios) e **sem blip** nas
garagens de job/gang (police, ballas, families, lostmc, cartel).

## 4. Garagens que existem hoje

Públicas de carro (`vehicleType = CAR`):

| Nome no config | Label | Ponto de acesso (x, y, z) |
|---|---|---|
| `pillboxgarage` | Pillbox Garage Parking | `218.66, -804.08, 30.75` |
| `motelgarage` | Motel Parking | `275.58, -344.74, 45.17` |
| `sapcounsel` | San Andreas Parking | `-330.67, -781.12, 33.96` |
| `spanishave` | Spanish Ave Parking | `-1160.46, -741.04, 19.95` |
| `caears24` | Caears 24 Parking | `68.08, 13.15, 69.21` |
| `littleseoul` | Little Seoul Parking | `-463.51, -808.2, 30.54` |
| `lagunapi` | Laguna Parking | `363.85, 297.97, 103.5` |
| `airportp` | Airport Parking | `-796.07, -2023.26, 9.17` |
| `beachp` | Beach Parking | `-1184.21, -1509.65, 4.65` |
| `themotorhotel` | The Motor Hotel Parking | `1137.77, 2663.54, 37.9` |
| `liqourparking` | Liqour Parking | `960.68, 3609.32, 32.98` |
| `shoreparking` | Shore Parking | `1726.9, 3710.38, 34.26` |
| `haanparking` | Bell Farms Parking | `78.34, 6418.74, 31.28` |
| `dumbogarage` | Dumbo Private Parking | `157.26, -3240.00, 7.00` |

De job/gang (sem blip, exigem o grupo): `police` (`454.6, -1017.4`), `ballas`,
`families`, `lostmc`, `cartel`.

Aviação: `intairport` (hangar do aeroporto), `higginsheli`, `airsshores`.
Barcos: `lsymc`, `paleto`, `millars`.
Pátios (`DEPOT`, estado `OUT`/`IMPOUNDED`): `impoundlot` (`400.45, -1630.87`),
`airdepot`, `seadepot`.

> **Não confundir** as duas coisas da polícia: a **frota da PM** (spawn de viatura
> do `qbx_police`, em `452.0, -996.0` e `463.0, -1019.0`) é do `qbx_police`. A
> garagem `police` do `qbx_garages` serve para **veículo próprio** de quem tem o
> job `police` — hoje ela fica vazia porque ninguém tem carro registrado como
> policial.

## 5. Como testar

1. `/darcarro sultan` (admin de plantão) — cria o carro na `pillboxgarage`.
   Já deixei um **Sultan placa `TST0001`** semeado na sua conta.
2. Vá até o Pillbox (`218.66, -804.08, 30.75`, tem blip "Public Parking") ou
   use `/tpm` com o waypoint.
3. No marcador, **E** abre o menu → escolha o Sultan → **Retirar**.
4. O carro sai no spawn point, com `state = 0 (OUT)` no banco.
5. Dirija de volta para a área e aperte **E** para **guardar**.
   O `qbx_garages` apaga a entidade e volta o `state` para `1 (GARAGED)`.
6. Para conferir no banco:

```bash
mariadb qbox -e "SELECT id, vehicle, plate, garage, state, depotprice FROM player_vehicles;"
```

## 6. `/darcarro` — helper de laboratório

`resources/local/srv1_garagem/` (novo, 1.0.0):

```text
/darcarro <modelo> [garagem]     # default: pillboxgarage
/darcarro police police          # precisa job police
```

Valida no **servidor**: admin de plantão (`IsOptin`), modelo em
`qbx_core:GetVehiclesByName()` (senão o `calculateImpoundFee` do `qbx_garages`
estoura em `VEHICLES[model].price`), garagem em `qbx_garages:GetGarages()` e
job/gang quando a garagem exige (`HasPrimaryGroup`). Depois chama
`qbx_vehicles:CreatePlayerVehicle` com `garage`, que grava `state = GARAGED`.

Não é loja: não cobra, não dá chave. Serve só para testar a garagem — quando a
loja entrar, é só tirar o `ensure` do `server.cfg`.

## 7. O que ainda falta (F4f partes 2 e 3)

| Item | Por quê |
|---|---|
| ~~`qbx_vehicleshop`~~ | **instalado** (01/11/2026) — compra grava em `player_vehicles` com `state = OUT` e `garage = NULL`; só entra na garagem depois de estacionar |
| ~~`qbx_vehiclekeys`~~ | **instalado** (01/11/2026) — chave entregue pela garagem/loja |
| CRLV / documento do veículo | não existe ainda; a placa é o identificador |
| Imposto/seguro do veículo | `qbx_garages` não cobra aluguel; é config de servidor |
| `qbx_police` → `impound` | o comando `/impound` da PM manda o carro para `impoundlot`; testar o ciclo completo com o pátio |

## 8. Gate (`srv1_selftest`) — 47/47

Novos checks:

```text
[SELFTEST] OK    recurso qbx_police
[SELFTEST] OK    recurso qbx_garages
[SELFTEST] OK    recurso srv1_garagem
[SELFTEST] OK    export qbx_garages:GetGarages
[SELFTEST] OK    export qbx_vehicles:CreatePlayerVehicle
[SELFTEST] OK    banco: colunas de garagem em player_vehicles
```

## 9. Pegadinhas

- **`/car` não persiste.** O comando do `qbx_core` só spawna; não cria linha em
  `player_vehicles`, então o carro nunca aparece na garagem.
- **`player_vehicles` vazia = garagem vazia.** Não é bug; é falta de loja.
- **`autoRespawn = false`**: em restart de script, carro que está `OUT` fica
  `OUT` (vai para o pátio), não volta sozinho para a garagem.
- **Garagem de job não tem blip** por padrão — é proposital no upstream. Se
  quiser blip, adicione `blip = { name = 'PM', sprite = 357, color = 29 }` no
  `accessPoints` ou deixe o `srv1_jobblips` cuidar do marcador.
- **`garage.groups`** aceita string (`'police'`), array (`{'police','bcso'}`) ou
  hash (`{ police = 0 }`) — o `HasPrimaryGroup` do core entende os três.
