# F4r — Arremesso pelo para-brisa e sons de cinto/mochila

- Data: 2026-11-08
- Resources: `srv1_seatbelt` 1.1.0 (local), `srv1_hud` 1.2.0 (local)
- Sem patch em terceiro: `ox_inventory` e `npwd` não foram tocados.

## 1. Arremesso pelo para-brisa (`srv1_seatbelt`)

Antes: qualquer batida acima de 10 m/s sem cinto fazia
`TaskLeaveVehicle(ped, veh, 4160)` + ragdoll + dano aleatório 5–20. O ped saía
pela porta.

Agora existem dois caminhos, decididos pela velocidade **antes** do impacto:

| Velocidade | Caminho |
|---|---|
| < 12 m/s (~43 km/h) | porta: comportamento antigo (ragdoll + dano 5–20) |
| ≥ 12 m/s | **para-brisa**: quebra o vidro, joga o ped e aplica dano proporcional |

Fluxo do arremesso (`client/main.lua`, `ejectThroughWindscreen`):

1. `SmashVehicleWindow(veh, 6)` — `eWindowId.VEH_EXT_WINDSCREEN = 6`
   (confirmado no acervo `native:VEHICLE:0x46E571A0E20D01F1`).
2. Calcula antes de sair: `GetEntityForwardVector(veh)` e o ponto
   `GetOffsetFromEntityInWorldCoords(veh, 0, 1.2, 0.35)` (à frente do vidro).
3. `SetEntityNoCollisionEntity(ped, veh, true)` → `TaskLeaveVehicle(ped, veh, 4160)`.
4. Espera o jogo tirar o ped do veículo (máx. 600 ms).
5. `SetEntityCoordsNoOffset` no ponto do para-brisa,
   `SetEntityVelocity(ped, fwd * force + lift)` onde
   `force = min(speed * 0.75, 28)` e `lift = 2.2`.
6. `SetPedCanRagdoll` + `SetPedToRagdoll(5500)`; colisão com o carro devolvida
   em 700 ms (senão o ped cai pelo mapa).
7. `ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.35)` só acima de 20 m/s.
8. Dano = `clamp(speed * 1.8, 8, 55)`, piso em 1 de vida (`lethal = false`).

Config em `shared/config.lua`:

```lua
Config.crash.windshield = {
    enabled = true,
    minSpeed = 12.0, force = 0.75, maxForce = 28.0, lift = 2.2,
    damagePerMs = 1.8, minDamage = 8, maxDamage = 55, lethal = false,
}
```

Guardas: `ejectBusy` impede re-ejeção durante o voo (o carro segue
desacelerando e dispararia o gatilho de novo); ped morto (`health <= 0`) não é
arremessado; se o ped for deletado no meio, a thread libera o `ejectBusy`.

## 2. Sons (`srv1_hud`)

Arquivos próprios em `html/audio/` (todos **CC0**, origem em
`html/audio/LICENSE.md`):

| Nome | Uso |
|---|---|
| `buckle_on.ogg` | afivelar o cinto |
| `buckle_off.ogg` | soltar o cinto |
| `zipper_open.ogg` | abrir inventário/mochila |
| `zipper_close.ogg` | fechar inventário |

Caminho único: `HUD.sound(nome)` → `SendNUIMessage({action='sound'})` →
`html/audio.js` toca o `.ogg` (pool de 3, `catch` silencioso, pré-carregado).

Gatilhos:

- **Cinto**: `srv1_seatbelt` troca o `PlaySoundFrontend('NAV_UP_DOWN')` por
  `TriggerEvent('srv1_hud:sound', 'buckle_on'|'buckle_off')`, com fallback para
  o som nativo se o `srv1_hud` não estiver no ar. O auto-off ao sair do carro
  continua silencioso (`setBelt(false, true)`).
- **Mochila**: `client/sound.lua` observa `LocalPlayer.state.invOpen` (statebag
  local que o `ox_inventory` publica ao abrir inventário, stash, porta-malas e
  drop). Nenhum patch no inventário; a cada transição toca zíper (abrir) ou
  clique (fechar).

Config em `shared/config.lua`:

```lua
Config.Sound = { enabled = true, volume = 0.55, buckle = true, zipper = true }
```

## 3. Aplicar

```bash
scripts/install-local.sh srv1_seatbelt srv1_hud
systemctl restart fivem   # 0 Access denied, selftest 79/79
```

## 4. Teste em jogo

1. 30 km/h sem cinto, batida frontal → vidro estilhaça, ped atravessa e cai à frente.
2. 100 km/h → voa mais longe, dano maior, **não morre**.
3. Batida leve (< 43 km/h) → sai pela porta (comportamento antigo).
4. Com cinto → nada acontece.
5. `B` afivelar → som de engate; `B` soltar → clique curto; sair do carro → silêncio.
6. Abrir inventário → zíper; fechar → clique; abrir porta-malas/stash/drop → zíper.
7. FPS do HUD inalterado (som é event-driven, fora do tick).

## 5. Pendências

- Aba **Sons** no menu `I` (volume + ligar/desligar por som) — entra junto com
  os templates de HUD na fase de UI.
- `Config.Sound` hoje é global do servidor; ao virar aba do menu, passa para KVP
  por jogador.
