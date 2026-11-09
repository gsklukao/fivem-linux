# F5p — Drag Clean: locais de interação e corrida rápida (marker + E)

Data: 09/11/2026. Resource: `srv1_arrancada` 0.13.0.

## Fonte

Coordenadas do repo <https://github.com/exemplo/vrp-racing> (`config.lua`:
`Locations`, `StartPositions`, `FinishLinePoints`, `RegistroCorrida`), que usa
o mesmo asset do `srv1_dragclean` (`Drag_Clean_v1.0.ymap`, Sandy Shores).

O vrp-racing é vRP e mede o tempo no **cliente**, sem validação; o slot 1/2 é
ignorado e a linha de chegada é testada como polilinha. Aproveitamos só as
coordenadas — o tempo continua no servidor (`server/timing.lua`).

## Conversão (bearing 255.57 → heading 104.43)

| Ponto | d | l | z | Origem (vrp) |
|---|---|---|---|---|
| Largada faixa A | 0,00 | 0,00 | 39,91 | `StartPositions.Disputa1` 1575.85, 3221.53 |
| Largada faixa B | 0,00 | -9,61 | 39,91 | `StartPositions.Disputa2` 1577.92, 3212.14 |
| Chegada (eixo) | 398,26 | 0,00 | 40,46 | `FinishLinePoints[1]` 1190.15, 3122.29 |
| Largura da chegada | 398,26 | 0 → -17,68 | — | os 6 `FinishLinePoints` |
| Treino | -44,22 | -1,86 | 39,91 | `Locations.Treino` 1619.14, 3230.75 |
| Disputa A | -12,28 | -2,34 | 40,41 | `Locations.Disputa1` 1588.33, 3222.32 |
| Disputa B | -12,39 | -8,61 | 40,41 | `Locations.Disputa2` 1589.99, 3216.28 |
| Registro | -38,86 | -6,88 | 39,91 | `RegistroCorrida` 1615.2, 3224.55 |

A chegada tem que ser o **primeiro** ponto da linha (l≈0). Usar o meio da
transversal giraria o eixo em ~1,3°.

## O que entrou

1. **`client/marker_interact.lua`** — camada genérica de marker + `E`
   (`MarkerInteract.add/remove/clear`). Um loop só, sleep adaptativo, respeita
   pausa, morte e painel aberto. Serve para qualquer outro ponto no futuro.
2. **`config/tracks.lua`** — a pista `dragclean` ganhou `lanes` (A em l=0,
   B em l=-9,61), `laneOffset` 9,61, `finishLine` (l 0 → -17,68) e
   `interactions` (treino/disputa/registro) como semente.
3. **`server/quickrace.lua`** — corrida iniciada pelo jogador:
   - `quickSolo`: valida motorista/carro, cooldown, distância da pista, inicia
     `Timing.begin` com uma faixa e grava `srv1_drag_records` classe `quick`.
   - `quickDuel`: convite para o jogador mais próximo; no aceite, os dois vão
     para as faixas A/B e o vencedor sai do `Timing.winner`.
   - `quickRecords`: top 5 da classe `quick` para o marker de registro.
4. **`client/quickrace.lua`** — registra os markers a partir do servidor
   (`data/points.json`) com fallback para o config; desenha as linhas de
   largada (verde) e chegada (vermelha) no chão; trata convite/recusa.
5. **`server/points.lua`** — `interactions` virou lista por pista, editável
   pelo painel (`interactionSave`/`interactionDelete`), semeada do config uma
   vez (`seeded: true` no `points.json`). Broadcast público
   `srv1_arrancada:interactions`.
6. **`web/app.js`** — seção **Locais de interação** em cada card de pista:
   “Treino aqui”, “Disputa aqui”, “Registro aqui”, Ir e Remover.

## Fluxo no jogo

1. Chegar em Sandy (`1619, 3230`), marker amarelo/verde do **Treino**.
2. `E` com carro → `quickSolo` → teleporte para a faixa A, árvore de 4 s,
   ET/RT/trap no notify e recorde na classe `quick`.
3. **Disputa**: `E` com outro jogador em até 15 m → ele recebe o convite;
   aceitando, cada um vai para sua faixa.
4. **Registro**: `E` a pé → top 5 de tempos da pista.

Uma bateria por vez (`Timing` é global). Se houver evento de staff ativo, a
corrida rápida recusa com “pista ocupada”.

## Segurança

- Tempo, RT, queima e DNF são medidos no servidor (`Timing.sample`).
- Só o motorista corre (`GetPedInVehicleSeat(veh, -1) == ped`).
- Cooldown por jogador (`Arrancada.quick.cooldown`, 20 s) e raio de 250 m.
- O teleporte de largada tem ack (`srv1_arrancada:placed`): a amostragem só
  começa depois, para latência não virar queima de largada.

## Deploy

- `rsync`/`install-local.sh`: o script agora **preserva `data/*.json`**
  (antes o `rm -rf` apagava pontos, NPCs e locais criados no jogo).
- `data/points.json` nasce semeado; `data/points.example.json` documenta o
  formato.

## Testes

Offline (todos verdes):

```bash
lua tests/double_spec.lua
lua tests/client_load_spec.lua
lua tests/client_runtime_spec.lua
lua tests/timing_cp_spec.lua
```

Em jogo (pendente de jogador):

1. `E` no treino → carro na faixa A, ET/RT e recorde no painel.
2. Dois personagens: disputa → convite, faixas A/B, queima decide.
3. `E` no registro → top 5.
4. Painel → Pistas → adicionar “Treino aqui” na lsia e conferir o marker.
5. Reiniciar o servidor e ver os locais persistidos (sem re-semear).

## Correção 0.13.2 (teste em jogo)

O primeiro teste real (pista do norte, marker de treino) respondeu só "falhou".
Causa no F8/servidor:

```text
SCRIPT ERROR: @srv1_arrancada/server/quickrace.lua:55:
attempt to call a nil value (global 'GetDisplayNameFromVehicleModel')
```

`GetDisplayNameFromVehicleModel` é native de **client**; no server é `nil`.
A inscrição manual (`server/main.lua`) tinha o mesmo problema latente, e a
placa usava `exports.qbx_vehicles:GetPlate`, que **não existe** (o resource
exporta `GetPlayerVehicles`, `GetVehicleIdByPlate` etc., não `GetPlate`) — a
placa sempre ia vazia.

Correção: `server/vehicle_info.lua` com `VehicleInfo.name(veh)`
(`exports.qbx_core:GetVehiclesByHash` → `name`, fallback `veiculo`) e
`VehicleInfo.plate(veh)` (`GetVehicleNumberPlateText`, native que o servidor
expõe; o próprio qbx_core usa em `server/vehicle-persistence.lua`).

Testes que cobrem o caso: `lua tests/vehicle_info_spec.lua` e
`lua tests/quickrace_spec.lua` (quickSolo, quickDuel, quickRecords e lista de
carros, com stubs de FiveM/DB).

Junto foi corrigido o erro repetido no F8 do `srv1_galpoes`:
`GetGroundZFor3dCoord` → `GetGroundZFor_3dCoord` (native real,
`MISC:GET_GROUND_Z_FOR_3D_COORD`).

## Pendente

- `lsia` e `sandy` sem locais: criar com o personagem pelo painel (mesma
  lógica), como combinado.
- Sem lista de carros permitidos na corrida rápida (`vehicles = any`);
  as listas `Recommended`/`NotRecommended` do vrp podem virar classes depois.
