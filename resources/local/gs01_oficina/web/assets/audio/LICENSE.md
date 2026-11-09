# Áudio do srv1_oficina

Todos os arquivos desta pasta foram **gerados neste repo com ffmpeg** (síntese
por `lavfi`: ruído marrom filtrado, senoides e tremolo), então são nossos e
podem ser redistribuídos com o resto do projeto (CC0 1.0, sem atribuição).

| Arquivo | Duração | Como foi gerado | Uso |
|---|---|---|---|
| `dyno_roll.ogg` | 4,0 s | ruído marrom + bandpass 380 Hz + seno 58 Hz + tremolo 6,5 Hz, em loop | rolo/ventoinha da célula; volume e `playbackRate` seguem o RPM |
| `dyno_beep.ogg` | 0,10 s | seno 1050 Hz com fade-out | bipe de início |
| `dyno_limit.ogg` | 0,75 s | seno 150 Hz com tremolo 24 Hz | limitador no pico |
| `dyno_end.ogg` | 0,56 s | 880 Hz + 1320 Hz defasados | resultado do pull |

Regra: áudio de NUI não entra em `html, body` (ver
`docs/BUGS/nui-fundo-opaco-cobre-tela.md`) e não depende de CDN. Volume padrão
em `Oficina.dyno.volume` (`config.lua`).
