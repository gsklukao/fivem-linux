# Áudios do srv1_hud — origem e licença

Todos os arquivos abaixo são **CC0 1.0 (domínio público)**: podem ser usados,
modificados e redistribuídos sem atribuição. O crédito fica registrado aqui
como cortesia e para rastrear a origem em caso de auditoria.

| Arquivo | Fonte | Autor | Licença | O que foi feito |
|---|---|---|---|---|
| `buckle_on.ogg` | <https://opengameart.org/content/equipment-clicks-ii> (`equipmentclicks.wav`) | qubodup | CC0 | mix de dois cliques do pack (metálico + grave, 35 ms de defasagem), corte em 0,36 s, fade-out, mono 48 kHz, ogg q5 |
| `buckle_off.ogg` | mesmo pack | qubodup | CC0 | clique metálico curto (0,17 s), −2,4 dB, fade-out, mono 48 kHz, ogg q5 |
| `zipper_open.ogg` | <https://opengameart.org/content/zipper> (`zipper-1_0.ogg`) | spookymodem | CC0 | 0,78 s iniciais, fade in/out, mono 48 kHz, ogg q5 |
| `zipper_close.ogg` | mesmo arquivo | spookymodem | CC0 | versão invertida (`areverse`) de 0,62 s, fade-out, mono 48 kHz, ogg q5 |

## Substituindo

O nome do arquivo é o contrato: `client/sound.lua` envia
`{ action = 'sound', name = '<nome>' }` e o NUI toca `html/audio/<nome>.ogg`.
Para trocar um som, basta sobrescrever o `.ogg` (mono, 48 kHz, curto) e
adicionar a nova origem nesta tabela.

Ferramentas usadas: `ffmpeg 8.0.1` (trim, `amix`, `adelay`, `alimiter`,
`areverse`, `libvorbis -q:a 5`), normalizado para pico ≈ −3 dBFS.
