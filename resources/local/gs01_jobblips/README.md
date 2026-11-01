# srv1_jobblips

**Cone invertido** (`MarkerTypeUpsideDownCone`), **texto 3D visivel de longe** e
**blip de curto alcance** em todo ponto de interacao do servidor.
Creditos: `servidor-de-teste / XxKingxX` (MIT).

## O que ele faz

Dois conjuntos de pontos, ambos desenhados igual (cone flutuante + nome em 3D):

| Conjunto | Quem ve | Onde configurar |
|---|---|---|
| `Config.Jobs` | so quem tem o job (police, ambulance, mechanic...) | `shared/config.lua` |
| `Config.Pontos` | todo mundo (garagem, loja, roupa, prefeitura, hospital) | `shared/config.lua` |

- **Marker**: cone invertido (`type = 0`), 1,5 m acima do piso
  (`Config.MarkerZOffset`), visivel a ate 40 m (`Config.ShowMarkerDistance`).
  O tipo e global (`Config.MarkerType`); cada `tipo` de ponto tem escala e cor
  proprias em `Config.MarkerPresets`.
- **Texto 3D**: nome do ponto flutuando a 2,9 m, visivel a ate 30 m
  (`Config.DrawTextDistance`), com **fade** no fim da distancia. Era 18 m e o
  jogador tinha que procurar o textUI que so aparecia a 1,2 m.
- **Lista gerada**: `shared/pontos.lua` (99 pontos) e produzido por
  `scripts/gen-pontos.lua` lendo a config dos resources donos. Nada de
  coordenada inventada. O `shared/merge.lua` junta a lista gerada no config
  manual sem duplicar coordenada (o nome curado a mao tem prioridade).
- **Blip**: sempre de **curto alcance** (`Config.BlipShortRange = true`): o mapa
  fica limpo e o icone so aparece quando o jogador chega perto.
- **Sem blip duplicado**: pontos cujo resource dono ja cria o icone usam
  `semBlip = true` (garagens do `qbx_garages`, PDM do `qbx_vehicleshop`,
  prefeitura do `qbx_cityhall`, roupas/barbearia/tatuagem do
  `illenium-appearance`, arsenal do `ox_inventory`).
- **Auto-cura**: blip apagado pelo jogo (respawn/streaming) e recriado a cada
  15 s (`Config.BlipCheckInterval`).
- Sem NUI, sem cursor, sem `SetNuiFocus`: nao interfere em inventario, pausa
  nem carteira.
- Com `Config.Debug = true`, o F8 mostra quantos pontos/blips foram criados.

## Tipos de ponto (`tipo`)

`servico`, `vestiario`, `garagem`, `loja`, `roupa`, `arma`, `apreensao` — cada
um tem cor e escala propria em `Config.MarkerPresets`.

## Gerar a lista de pontos

```bash
lua5.4 scripts/gen-pontos.lua
```

Le `qbx_police`, `qbx_garages`, `qbx_cityhall`, `qbx_vehicleshop`,
`illenium-appearance`, `ox_inventory` (shops e stashes) em
`/opt/fivem/server-data/resources`. Rode de novo depois de mudar qualquer uma
dessas configs — o `pontos.lua` nao se atualiza sozinho.

> O **Mercado Negro** (`BlackMarketArms`) fica fora da lista de proposito: ele
> nao tem `targets` no `ox_inventory` e so abre pelo comando `/ilegal`
> (`srv1_ilegal`).

## Adicionar um ponto manual

```lua
-- shared/config.lua
Config.Pontos[#Config.Pontos + 1] = {
    label = 'Minha Loja',
    tipo = 'loja',
    coords = vec3(x, y, z),
    sprite = 326,
    color = 5,
    -- semBlip = true, -- use quando outro resource ja cria o blip
}
```

Rodar `scripts/install-local.sh srv1_jobblips` e `fivem restart -y` para aplicar.

## Regra do projeto

100% client-side e **so desenha**: nao le dado do jogador, nao grava nada e nao
decide nada (ADR-001 / `docs/_lab/regra-cliente-servidor.md`). O job vem do
`QBX.PlayerData`, preenchido pelo servidor.
