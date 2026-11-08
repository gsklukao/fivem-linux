# srv1_arrancada_maps

Pistas de arrancada nos dois aeroportos do mapa — **LSIA (sul)** e **Sandy Shores (norte)** —
com props, blips, markers e ferramentas de calibração. Versão **0.1.1**.

O layout é **paramétrico**: origem + rumo + distância. Nenhuma posição de prop é chutada no
código; tudo é calculado a partir do eixo da pista. Os presets são ponto de partida e estão
marcados como `calibrated = false` até serem ajustados no jogo.

## Instalação

```bash
scripts/install-local.sh srv1_arrancada_maps
```

No `server.cfg`:

```cfg
ensure srv1_arrancada_maps
```

Depende de `ox_lib`.

## Comandos

| Comando | O que faz |
|---|---|
| `/pista info` | lista as pistas, distância, rumo e se estão calibradas |
| `/pista origem` | grava a posição atual como origem |
| `/pista rumo` | grava o heading atual como rumo |
| `/pista testar` | constrói um preview de 402 m na sua frente |
| `/pista limpar` | remove o preview |
| `/pista construir` | reconstrói as pistas do config |
| `/pista salvar` | imprime o bloco para colar no config (console F8) |
| `/pista tp <id>` | teleporta para a largada (ACE `srv1.pista`) |

## Calibração (na ordem)

1. Vá ao aeroporto e pare **na linha de largada**, olhando para o fim da pista.
2. `/pista origem` — grava x, y, z.
3. `/pista rumo` — grava o heading como bearing.
4. `/pista testar` — nasce o preview de 402 m.
5. Confira: carro no centro da faixa, cones paralelos, nada flutuando.
6. `/pista salvar` — copie o bloco e cole em `config/tracks.lua`, no bloco da pista.
7. `restart srv1_arrancada_maps`.

Para pista de 1/8 (Sandy), ajuste `distance = 201.17` e a chegada do marker/gate.

### Liberar o teleporte

```cfg
add_ace group.admin srv1.pista allow
```

## Config (`config/tracks.lua`)

| Campo | Significado |
|---|---|
| `origin` | ponto da linha de largada (`vec3`) |
| `bearing` | rumo em graus, 0 = norte, 90 = leste |
| `distance` | 402.34 (1/4) ou 201.17 (1/8) |
| `shutdown` | metros de frenagem |
| `laneOffset` | centro de cada faixa em relação à centerline |
| `markers` | `d` (distância), `l` (lateral), cor e escala |
| `gates` | props de largada/chegada |
| `edges` | props repetidos nas laterais (`from`, `to`, `step`, `l`) |
| `extras` | props pontuais |
| `spawn` | ponto do `/pista tp` |

## Props

Cones `prop_mp_cone_01`, barreiras `prop_barrier_work05`, luzes `prop_air_lights_02a` e
`prop_air_conelight`, placa `prop_sign_road_01a`. Modelo inválido é ignorado com log — o
resource não quebra.

Props são **locais** (`CreateObject` com `isNetwork = false`): cada cliente cria os mesmos
objetos. São congelados, com colisão só onde faz sentido (cone não colide), e apagados em
`onResourceStop`.

## API para o resource de corrida

```lua
local track = exports.srv1_arrancada_maps:getTrack('lsia')
local p     = exports.srv1_arrancada_maps:getPoint('lsia', 402.34, 0.0)
local rot   = exports.srv1_arrancada_maps:getRotation('lsia')
```

## Limitações conhecidas

- Presets **não calibrados**: a primeira execução no servidor deve ser a calibração.
- Sem trigger de largada/chegada ainda — isso é do resource de corrida.
- Sem arquibancada/paddock/MLO nesta versão.

## Próximo

- `srv1_arrancada` (núcleo): evento, bateria, tree, tempo, classes.
- Painel NUI dentro do MLO.
- NPCs de bilheteria, vistoria e aposta.
