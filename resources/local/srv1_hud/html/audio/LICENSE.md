# Áudios do srv1_hud — origem e licença

Todos os arquivos abaixo são **CC0 1.0 (domínio público)**: podem ser usados,
modificados e redistribuídos sem atribuição. O crédito fica registrado aqui
como cortesia e para rastrear a origem em caso de auditoria.

| Arquivo | Fonte | Autor | Licença | O que foi feito |
|---|---|---|---|---|
| `buckle_on.ogg` | <https://opengameart.org/content/equipment-clicks-ii> (`equipmentclicks.wav`) | qubodup | CC0 | mix de dois cliques do pack (metálico + grave, 35 ms de defasagem), corte em 0,36 s, fade-out |
| `buckle_off.ogg` | mesmo pack | qubodup | CC0 | clique metálico curto (0,17 s), fade-out |
| `zipper_open.ogg` | <https://opengameart.org/content/zipper> (`zipper-1_0.ogg`) | spookymodem | CC0 | 0,78 s iniciais, fade in/out |
| `zipper_close.ogg` | mesmo arquivo | spookymodem | CC0 | versão invertida (`areverse`) de 0,62 s, fade-out |
| `chest_open.ogg` | <https://opengameart.org/content/open-chest-sfx> (`open chest_0.wav`) | (autor da página) | CC0 | 1,42 s de dobradiça/tampa, fade-out |
| `chest_close.ogg` | mesmo arquivo | (autor da página) | CC0 | invertido, 0,95 s (tampa descendo + tranco) |
| `trunk_open.ogg` | `equipmentclicks.wav` | qubodup | CC0 | clique metálico rebaixado (`asetrate` 0,78) + thud atrasado, 0,5 s |
| `trunk_close.ogg` | `equipmentclicks.wav` | qubodup | CC0 | mesma receita, mais curto e seco (0,4 s) |
| `glovebox_open.ogg` | `equipmentclicks.wav` | qubodup | CC0 | clique agudo (`asetrate` 1,18), 0,13 s |
| `glovebox_close.ogg` | `equipmentclicks.wav` | qubodup | CC0 | clique curto, 0,10 s |
| `click_open.ogg` | `equipmentclicks.wav` | qubodup | CC0 | clique neutro (loja/bancada/inspeção), 0,12 s |
| `click_close.ogg` | `equipmentclicks.wav` | qubodup | CC0 | clique neutro mais baixo, 0,10 s |

Todos: mono, 48 kHz, ogg vorbis `-q:a 5`, pico normalizado em ≈ −3 dBFS.

## Qual som toca quando

O `ox_inventory` publica `LocalPlayer.state.invType` (patch
`patches/ox_inventory-f4s-inv-type.patch`) e o `srv1_hud/client/sound.lua`
traduz o tipo para uma família:

| `invType` | Família | Som |
|---|---|---|
| `player`, `drop`, `newdrop` | zipper | mochila/sacola |
| `stash`, `container`, `policeevidence` | chest | baú/caixa |
| `trunk`, `dumpster` | trunk | porta-malas/caçamba |
| `glovebox` | glovebox | porta-luvas |
| `shop`, `crafting`, `inspect`, desconhecido | click | clique neutro |

## Substituindo

O nome do arquivo é o contrato: `HUD.sound('<familia>_open')` toca
`html/audio/<familia>_open.ogg`. Para trocar um som, sobrescreva o `.ogg`
(mono, 48 kHz, curto) e registre a nova origem nesta tabela.

Ferramentas: `ffmpeg 8.0.1` (`atrim`, `amix`, `adelay`, `alimiter`, `areverse`,
`asetrate`, `libvorbis -q:a 5`).
