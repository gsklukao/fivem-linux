# F5m — RaceWars LSIA: mapa do Map Editor + painel admin

Data: 08/11/2026. Resource: `srv1_racewars` 0.2.0.
Fonte: Ultimate RACEWARS [ALPHA] (pantyshot, gta5-mods.com), `RaceWars.xml`.

## Pedido

Inserir o `.rar` do RaceWars como resource, pré-carregar o mapa, listar os
carros muscle/potentes permitidos e ter um painel full admin para conferir
todos os props, blip, texto e posição dos NPCs.

> Licença: o README do pacote proíbe duplicar/publicar sem permissão do autor.
> Uso aqui é privado no servidor; se o repo for público, não versionar os
> configs derivados sem autorização.

## O que o arquivo é

O `.rar` traz um **XML do Map Editor**, não um `.ymap`. Ele contém:

| Tipo | Qtd. | Observação |
|---|---:|---|
| Prop | 959 | 153 modelos, todos com nome resolvido |
| Ped | 231 | 110 modelos, com `Action` (cenário) e heading |
| Vehicle | 58 | carros estáticos do car show |
| Total | 1.248 | tudo dentro de ~394 m do centro dos props |

Converter XML → `.ymap` exigiria CodeWalker (Windows) e ainda perderia peds e
veículos. A decisão foi **streaming local**: o resource cria as entidades no
cliente por proximidade. Ver `docs/DECISOES/ADR-006-racewars-streaming-local.md`.

## Geração dos dados

`scripts/gen-racewars.py` lê o XML + bases públicas do GTA V e escreve:

- `config/props.lua` (modelo, x/y/z, quaternion)
- `config/peds.lua` (modelo, x/y/z, heading, cenário)
- `config/vehicles.lua` (modelo, x/y/z, heading, quaternion)
- `config/venue.lua` (centro dos props; raio 400 m cobre tudo; unload 460)
- `config/cars.lua` (137 permitidos)
- `CARROS.md` (tabela legível)

A ação do Map Editor vira cenário GTA (`Party` → `WORLD_HUMAN_PARTYING`,
`Smoke 2` → `WORLD_HUMAN_SMOKING_POT`, etc.). Ação desconhecida deixa o ped
parado. O raio foi derivado do mapa inteiro, não só dos props (antes 300 m
deixava 2 entidades de fora).

O XML guarda peds/veículos com o **Z do centro** da entidade (ped ~+1 m,
carro ~+0,5 m acima do solo). No spawn, `PlaceObjectOnGroundProperly` e
`SetVehicleOnGroundProperly` assentam no chão; o painel captura o Z do solo
(`GetEntityHeightAboveGround`) para não criar prop flutuando.

## Carros permitidos

- **79 muscle**: todos os `MUSCLE`, menos armados/blindados/Arena War.
- **58 potentes**: `SUPER`/`SPORTS` com `InitialDriveMaxFlatVel >= 52 m/s`.
- Fora: qualquer veículo com `Weapons` no `vehicles.json`, `dukes2`, `ruiner2/3`,
  `tampa3`, Arena War e `voltic2` (foguete).
- Classe: `hp > 350` = **pro**; resto = **street**. HP é estimativa
  (`InitialDriveForce * Mass * 0.67`).

## Resource

- `client/map.lua`: cria/remove props, peds e carros locais; preload; destaque.
- `client/thumbs.lua`: miniaturas dos props via `screenshot-basic` (cache).
- `client/placement.lua`: cópia local que segue a mira; Enter grava, Backspace
  cancela; Q/E gira.
- `client/extras.lua`: blips e textos 3D.
- `server/state.lua`: overrides, removidos, adicionados, blips/textos e
  `data/state.json` (runtime, ignorado pelo git). Valida modelo, coordenada,
  texto, sprite, cor e limites.
- `server/main.lua`: ACE `racewars.admin` **ou** `admin`; callbacks; broadcast.
- `web/`: painel NUI com abas Mapa, Props, NPCs, Carros do show, Textos 3D,
  Blips e Permitidos.

Props/peds/carros são **locais** (`isNetwork=false`). O mapa não gasta entity id
do servidor e todos os clientes veem o mesmo conteúdo; o estado é global.

## Como testar

1. `ensure srv1_racewars` e `add_ace group.admin racewars.admin allow`.
2. Entrar em LSIA; o blip padrão fica no centro (-1071, -2950) e o mapa carrega
   em ~1 s (25 entidades por tick).
3. `/racewars` (ou **F6**) → aba **Mapa**: conferir contadores; **Precarregar tudo** cria as
   1.248 entidades.
4. Aba **Props**: conferir a galeria (miniatura gerada no jogo), buscar
   `prop_const_fence03a_cr`, **Ver** (destaque 15 s), **TP**, **Editar**
   (mover para a posição atual), **Remover/Restaurar**.
5. **Duplicar** um prop: o painel fecha, a cópia segue a mira; **Q/E** gira,
   **Enter** grava, **Backspace** cancela. Conferir que o card novo aparece e
   que os outros jogadores veem o prop.
6. Aba **NPCs**: conferir cenário (`WORLD_HUMAN_*`) e heading; mover um ped.
7. Aba **Textos 3D** / **Blips**: criar na posição, editar, desligar e excluir.
8. Aba **Permitidos**: filtrar muscle/pro, spawnar um carro de teste.
9. Reiniciar o resource e conferir que overrides/blips/textos voltaram do
   `data/state.json`.

## Limitações

- Sem LOD; é arena de evento, não mapa global.
- 1.248 entidades locais no auge; preload é para conferência.
- Miniaturas exigem `screenshot-basic` e mudam a câmera por ~0,3 s cada.
- Colocação/duplicação ainda não tem undo nem escala.
- Carros do show são estáticos; não têm física de garagem.
- `state.json` é por servidor (não por personagem).
- Nada disso mexe no `mri_Qadmin`: o painel é separado e usa ACE própria.
