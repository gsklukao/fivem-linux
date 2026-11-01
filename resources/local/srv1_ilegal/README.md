# srv1_ilegal

**Mercado Negro escondido.** O comando `/ilegal` revela o ponto para o jogador
(cone invertido + texto 3D); em cima dele, **E** abre a loja `BlackMarketArms`
do `ox_inventory`. Fora do comando, nao existe marker, blip nem menu.

## Por que existe

O `BlackMarketArms` do `ox_inventory` vem com `targets = { }` (tabela vazia).
Com `inventory:target "true"` o `ox_inventory` so cria zona quando `targets`
tem item — resultado: a loja **nao tinha interacao nenhuma** (nem marker, nem
textUI). E como o mercado negro nao deve aparecer no mapa para todo mundo, a
interacao ficou aqui, atras do comando.

O patch `patches/ox_inventory-f4g-shops.patch` tira esse `targets` vazio (e
conserta o `Medicine`, que tinha o mesmo problema). Com o patch, o servidor
consegue montar o shop por `type + id`; sem o patch o
`forceOpenInventory` nao acha a loja.

## Fluxo

| Quem | O que faz |
|---|---|
| jogador | digita `/ilegal` no chat |
| **servidor** | confere o job (`Config.TiposBloqueados` = `leo`, `Config.JobsBloqueados` = `police`), alterna revelado/escondido e avisa o cliente |
| cliente | desenha cone + texto 3D (60 m / 45 m) enquanto revelado |
| jogador | chega a 3 m e aperta **E** |
| cliente | pede `srv1_ilegal:server:abrir` |
| **servidor** | confere de novo o job e a **distancia**, e chama `exports.ox_inventory:forceOpenInventory(src, 'shop', { type, id })` |

O `/ilegal` e um **toggle**: digitar de novo esconde o ponto.

## Config (`config.lua`)

```lua
Config.Comando = 'ilegal'
Config.MercadoNegro = {
    loja = 'BlackMarketArms', id = 1,
    coords = vec3(309.09, -913.75, 56.46),
    marker = { type = 0, ... }, markerZOffset = 1.5,
    markerDistance = 60.0, textDistance = 45.0, interagirDistance = 3.0,
}
Config.TiposBloqueados = { 'leo' }
Config.JobsBloqueados = { 'police' }
```

A coordenada e a mesma do `ox_inventory/data/shops.lua` (`BlackMarketArms`).
Se mudar la, mude aqui tambem e rode `scripts/gen-pontos.lua` para conferir a
lista de pontos do `srv1_jobblips`.

## Regra do projeto

ADR-001 / `docs/_lab/regra-cliente-servidor.md`: o cliente so desenha e pede;
job, distancia e abertura da loja sao decididos no **servidor**.
