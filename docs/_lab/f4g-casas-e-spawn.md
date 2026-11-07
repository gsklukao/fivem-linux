# F4g — Casas e spawn (`qbx_spawn` + `qbx_properties`)

Status: **concluída em bancada em 01/11/2026**. Falta teste com jogador:
personagem novo caindo no seletor de spawn, comprar casa, entrar, guardar
item no baú e sair.

## Por que estes dois

Sem `qbx_spawn` o `qbx_core` chama `spawnDefault()` e joga todo personagem no
`defaultSpawn` do core, sem escolha. Casas no Qbox vêm do `qbx_properties`
(o `qbx_houses` antigo foi descontinuado e o README dele manda remover).
Os dois são feitos um para o outro: o `qbx_properties` usa o `qbx_spawn`
como front-end de spawn (`property_name` na lista de spawn).

## Ficha

| Item | Valor |
|---|---|
| `qbx_spawn` | `Qbox-project/qbx_spawn` **v0.1.1** (release zip) |
| `qbx_properties` | `Qbox-project/qbx_properties` **main**, `0.0.1` (sem release, alpha) |
| Pacotes | `/opt/fivem/packages/qbx_spawn.zip`, `qbx_properties-main.zip` (SHA em `SHA256SUMS`) |
| Pastas | `[qbox]/qbx_spawn`, `[qbox]/qbx_properties` |
| Depende | `qbx_core`, `ox_lib`, `oxmysql` — `ensure` depois do `qbx_core` |
| Patch | `patches/qbx_spawn-f4g-locale.patch` (`locales/pt-br.json`, 1 chave: `last_location`) |

## SQL

Três arquivos, na ordem (o `property_garages.sql` é `ALTER TABLE`):

```
property.sql           -> properties (+ FK para players.citizenid)
property_garages.sql   -> properties.garage
decorations.sql        -> properties_decorations
```

O `qbx_properties` **não** cria tabela própria de spawn: ele lê `properties`
para listar as casas do jogador.

## Fluxo de spawn (`qbx_core/client/character.lua`)

```lua
if GetResourceState('qbx_spawn') == 'missing' then
    spawnDefault()
elseif config.characters.startingApartment then
    TriggerEvent('apartments:client:setupSpawnUI', newData)
else
    TriggerEvent('qbx_core:client:spawnNoApartments')
end
```

`startingApartment` continua **`false`**: apartamento é do `qbx_apartments`,
que está arquivado ("Unmaintained") e substituído por spawn + properties.
Com `false`, o core emite `qbx_core:client:spawnNoApartments`, que é
exatamente o que o `qbx_spawn` escuta. Nada a patchear no core: a mudança
de `false` já estava feita na F4.

## Detalhes que morderam

- **`screenshots/` faz parte do manifest** (`files { 'screenshots/*.webp' }`,
  usado na prévia de móveis da decoração). Instalar sem ela gera
  `could not find file 'screenshots/*.webp'` no boot — 484 KB, não vale
  cortar.
- O boot mostra `Could not make hard link for ... qbx_properties/stream/...`:
  é só o cache de stream em outro filesystem (`cache/files` vs `resources`).
  Não impede o start; o resource sobe com "1 warning" e o stream funciona.
- **`qbx_properties` é alpha (0.0.1)**: o próprio README lista o que falta
  (realtor, aluguel, múltiplas casas no mesmo local, garagem por casa). Não
  tratar como "pronto de produção".

## Locale

`qbx_spawn` tem só `de/en/pl/pt` (pt-PT) e roda com `ox:locale "pt-br"` →
`last_location` aparecia cru. Patch adiciona `locales/pt-br.json`.
`qbx_properties` **já tem** `pt-br.json` no upstream.

## Verificação

- `srv1_selftest` → **61/61 ok** (`recurso qbx_spawn`, `recurso qbx_properties`,
  `banco: tabela properties`).
- Teste pendente em jogo: `/spawn` (ou o seletor automático ao escolher
  personagem), comprar casa com o realtor e usar o baú.

## Próximo passo (decisão sua)

`qbx_apartments` (arquivado) e `npwd` (celular, precisa schema + build)
seguem fora. Sem eles o servidor funciona: spawn é o seletor e a notificação
do `qbx_vehicleshop` cai no fallback.
