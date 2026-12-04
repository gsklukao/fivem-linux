# srv1_hud

HUD único do servidor-de-teste: status vitais, veículo, voz, bússola/rua e minimapa.
Visual *glass dark* com acento neon configurável. **Sem CDN** — fontes e
ícones vivem dentro do resource, então o HUD não quebra offline nem espera
rede para aparecer.

Substitui o `qbx_hud` (que fica na pasta, desativado).

## Instalação

`server.cfg`, depois de `ox_lib`/`qbx_core`:

```cfg
ensure srv1_hud
```

Instalar a partir do repo:

```bash
scripts/install-local.sh srv1_hud
fivem restart -y
```

## O que aparece

| Bloco | Onde | Fonte |
|---|---|---|
| Vida, colete, fome, sede | inferior esquerdo, acima do minimapa | `GetEntityHealth`, `GetPedArmour`, statebags `hunger`/`thirst` |
| Velocidade, marcha, combustível, motor | inferior direito (só em veículo) | `GetEntitySpeed`, `GetVehicleCurrentGear`, `GetVehicleFuelLevel`, `GetVehicleEngineHealth` |
| Voz (sussurro/normal/grito, falando, rádio) | superior esquerdo | `pma-voice`: `LocalPlayer.state.proximity` + `MumbleIsPlayerTalking` |
| Bússola, rua e bairro | superior centro | `GetEntityHeading`, `GetStreetNameAtCoord`, `GetNameOfZone` |
| Minimapa quadrado/redondo | inferior esquerdo | `.ytd` em `stream/` + `SetMinimapComponentPosition` |

Fome/sede zeradas trocam o rótulo para **Faminto/Sedento** e a pill pulsa em
vermelho. O dano não é do HUD: vem do `qbx_core` (ver abaixo).

## Menu (`I`)

- Liga/desliga status, veículo, voz e bússola.
- km/h ↔ mph.
- Quadrado ↔ redondo no minimapa (aplica na hora).
- Cinco presets de acento.
- **Restaurar padrão**.

As escolhas são salvas em KVP (`srv1_hud:settings`) no cliente — valem para
aquele PC, não sujam o banco.

## Metabolismo (qbx_core)

O HUD só desenha. Quem decide fome/sede é o core:

- `config/server.lua`: `hungerRate`/`thirstRate = 2.0833` → **100 → 0 em 4h**
  (`updateInterval = 5` min).
- `config/client.lua`: `statusGraceSeconds = 2400` (**40 min** de carência
  com fome/sede zerada) e `statusDamageIntervalSeconds = 240`
  (**dano a cada 4 min**, 10–20 HP).
- Patch: `patches/qbx_core-f4h-metabolismo-carencia.patch`.

## Performance

- Uma thread só; `200 ms` a pé, `100 ms` em veículo.
- Um `SendNUIMessage` por tick, e só quando o payload muda (`json.encode` +
  comparação).
- Rua/bairro consultados no máximo 1x/s.
- Nenhuma requisição externa.

## Estrutura

```text
srv1_hud/
├── fxmanifest.lua
├── shared/config.lua      tema, ticks, blocos, unidades
├── client/
│   ├── status.lua         vida/colete/fome/sede
│   ├── vehicle.lua        velocidade/marcha/combustível/motor
│   ├── voice.lua          pma-voice
│   ├── compass.lua        rumo + rua/bairro
│   ├── minimap.lua        forma e posição do radar
│   ├── menu.lua           keybind, KVP, NUI callbacks
│   └── main.lua           thread única + dirty check
├── html/                  NUI (vanilla, sem framework)
└── stream/                squaremap/circlemap/minimap .ytd
```

## Créditos e licença

- MIT.
- `stream/*.ytd`: copiados do [qbx_hud](https://github.com/Qbox-project/qbx_hud) (MIT).
- Fontes: Barlow Condensed e Inter (SIL Open Font License), `.woff2` locais
  em `html/fonts/`.
