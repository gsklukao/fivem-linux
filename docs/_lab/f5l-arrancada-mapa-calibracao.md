# F5l — Arrancada: aba Mapa, calibração persistida e permissões

Data: 08/11/2026. Versões: `srv1_arrancada` 0.9.5 · `srv1_arrancada_maps` 0.2.0.

## Problema

1. `/arr painel` respondia **sem permissão** para o dono.
2. A pista era calibrada editando `config/tracks.lua` e reiniciando o resource.
3. Não havia como construir/limpar props nem teleportar pela interface.
4. F8: `attempt to index a nil value (global 'ox_target')` em `srv1_arrancada`
   (`npc.lua:162`, `control.lua:71`) e `srv1_oficina` (`shop.lua:29`).

## Causa

- **Permissão**: o painel checa `IsPlayerAceAllowed(src, 'srv1.arrancada')`, mas
  o ACE só existia na cabeça de quem escreveu. O txAdmin v8 não cria principal
  em runtime, então nada era concedido ao `group.admin`.
- **`ox_target`**: é **export**, não global. `ox_target:addLocalEntity` estoura;
  o certo é `exports.ox_target:addLocalEntity`. Como o erro acontecia dentro da
  thread de spawn, o NPC nascia sem alvo e a oficina não abria.
- **Calibração**: o config é estático; qualquer ajuste exigia editar Lua,
  reinstalar e reiniciar o servidor (o `fivem-send` não funciona: o txAdmin não
  lê o FIFO `/run/fivem/stdin`).

## Correção

### Permissões (`/opt/fivem/server-data/server.cfg` e `templates/server.cfg`)

```cfg
add_ace group.admin srv1.arrancada allow   # painel /arr painel + ações de staff
add_ace group.admin srv1.pista allow       # /pista tp e calibração
```

O `group.admin` já tem os `add_principal` do dono (`license2` e `fivem:`).

### `ox_target`

5 arquivos trocaram `ox_target:` por `exports.ox_target:`:
`srv1_arrancada/client/npc.lua`, `client/control.lua`,
`srv1_oficina/client/shop.lua`, `client/workshop.lua`, `client/office.lua`.
`srv1_drops` e `srv1_deathscreen` já usavam `exports.` — serviram de referência.

### Calibração persistida (`srv1_arrancada_maps` 0.2.0)

- `client/calibration.lua`: pede `data/calibration.json` no boot, aplica em
  `Tracks` e marca `Calibration.ready`; o `builder.lua` espera esse flag (teto
  de 5 s) antes do primeiro build.
- `server/state.lua`: lê o arquivo no start, valida com ACE `srv1.pista` ao
  salvar (`saveCalibration`), grava com `SaveResourceFile` e dispara
  `calibrationChanged` para todos reconstruírem na hora.
- Comandos: `/pista gravar <id>` (usa a posição/rumo atuais ou o que foi
  capturado por `/pista origem|rumo`). `/pista salvar` continua imprimindo o
  bloco Lua, para quem preferir fixar no config.
- Só **origem** e **rumo** são calibráveis. `distance` (LSIA 402,34 m; Sandy
  201,17 m) segue no config, porque é medida da pista, não do ponto de largada.
- `data/calibration.json` é runtime: está no `.gitignore`/`.ignore`;
  `data/.gitkeep` mantém a pasta.

### Aba Mapa no painel (`srv1_arrancada` 0.9.5)

- `panelSnapshot` devolve `tracks` (via export server-side `getTrack`).
- `client/panel.lua`: callback `mapAction` → exports `buildAll`, `clearProps`,
  `previewHere`, `calibrateHere`, `teleportTo`.
- `web/app.js`: aba **Mapa** (só staff) com um cartão por pista (tag
  *calibrada* / *preset*, distância, rumo) e botões **Teleportar** e
  **Calibrar aqui**, além de **Construir pistas**, **Limpar props** e
  **Preview aqui**.

## Como usar em jogo

```
/arr painel            → aba Mapa → Teleportar (vai para a largada da pista)
                        → posicionar o carro na linha, apontar para o fim
                        → Calibrar aqui
```

Equivalente por comando:

```
/pista tp lsia
/pista origem          # grava posição
/pista rumo            # grava heading
/pista gravar lsia     # persiste e reconstrói em todos
```

O aviso de boot `pista "lsia"/"sandy" NAO calibrada (preset aproximado)` some
depois da primeira gravação.

## Validação

- `luac -p` em todos os `.lua` tocados e `node --check web/app.js`: ok.
- Restart: `v0.9.5`, `v0.2.0`, `v0.16.1` carregados; `SELFTEST 106/106 ok`.
- Falta o teste visual em jogo (NPC da oficina, aba Mapa, calibração).

## Ver também

- `docs/_lab/f5-arrancada-maps.md` (layout paramétrico)
- `docs/_lab/f5c-arrancada-painel.md` (painel original)
- `docs/BUGS/nui-fundo-opaco-cobre-tela.md` (tela preta da NUI)
- `patches/qbx_garages-todos-carros-todas-garagens.patch` (todas as garagens)
