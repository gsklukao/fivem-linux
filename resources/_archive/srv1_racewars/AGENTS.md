# AGENTS.md — srv1_racewars

## O que é
- Tipo: client + server (Qbox/ox), NUI (painel admin). Versão: 0.2.0.
- Destino de instalação: `/opt/fivem/server-data/resources/[local]/srv1_racewars`.
- Patch nosso: nenhum (resource próprio).
- Fonte do mapa: `packages/racewars/Racewars/RaceWars.xml` (Map Editor, não é ymap).

## Mapa
```text
srv1_racewars/
├── config/props.lua      GERADO: 959 props
├── config/peds.lua       GERADO: 231 peds (heading + cenário)
├── config/vehicles.lua   GERADO: 58 carros do show
├── config/cars.lua       GERADO: 137 carros permitidos
├── config/venue.lua      GERADO: centro, bounds e raios
├── config/settings.lua   padrões do evento (ACE, blip/texto, limites)
├── client/map.lua        streaming local de props/peds/carros + preload
├── client/thumbs.lua     miniaturas dos props (screenshot-basic, cache)
├── client/placement.lua  modo colocar/duplicar prop (mira + Q/E + Enter)
├── client/extras.lua     blips e textos 3D
├── client/panel.lua      ponte NUI, /racewars
├── server/state.lua      overrides/blips/textos + data/state.json
├── server/main.lua       ACE, callbacks e broadcast
└── web/                  painel NUI (index/style/app)
```

## Regras locais
- Props/peds/carros são **entidades locais** (`CreateObject/CreatePed/CreateVehicle`
  com `isNetwork=false`): todo cliente vê o mesmo mapa, sem entity id do servidor.
  Não trocar para networked sem medir o custo.
- O mapa NÃO é um `.ymap`. Não tentar converter o XML para ymap sem CodeWalker;
  peds e carros do show não caberiam no ymap de qualquer forma.
- `config/props.lua`, `peds.lua`, `vehicles.lua`, `cars.lua` e `venue.lua` são
  gerados por `scripts/gen-racewars.py`. Não editar à mão.
- Estado persistido em `data/state.json` (runtime, ignorado pelo git). O server
  valida tudo: coordenadas, modelo, texto, sprite, cor e limites.
- Permissão: ACE `racewars.admin` **ou** `admin` (grupo admin). O cliente nunca
  decide se pode abrir; `server/main.lua` checa em todo callback.
- Ao mexer no streaming, testar `/racewars preload` e conferir os contadores do
  painel; não aumentar `spawnBudget` sem necessidade.
- Miniatura: `screenshot-basic` é opcional; a captura sobe a câmera para um
  estúdio em `z=1000`, esconde HUD/radar e restaura tudo. Não gerar 153 de uma
  vez; a NUI pede só a página atual.
- Colocação: a cópia é local até o Enter. A posição final é validada e gravada
  pelo server (`add`); não gravar direto na NUI.
- `Q/E` usam controles 44/38 desabilitados no modo colocação; Enter/Backspace =
  176/177. Testar em jogo se o servidor tiver keybind conflitante.
- Ao fechar mudança: subir `version` no fxmanifest e no CHANGELOG.

## Onde mais olhar
- `docs/_lab/f5m-racewars-mapa.md` (decisão e uso).
- `CARROS.md` (tabela gerada dos 137 permitidos).
- `scripts/gen-racewars.py` (fonte dos configs).
