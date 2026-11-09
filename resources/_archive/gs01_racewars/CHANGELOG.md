# CHANGELOG — srv1_racewars

## 0.2.0 — 2026-11-08

- Galeria de props com miniatura gerada no jogo (`screenshot-basic`, cache).
- **Duplicar** prop: a cópia entra em modo colocação, segue a mira, gira com
  Q/E e confirma com Enter/Backspace.
- Adicionar prop e duplicar usam o mesmo modo de colocação (nada é gravado
  antes do Enter).
- Barra com Galeria/Lista na aba Props.

## 0.1.0 — 2026-11-08

- Mapa do Ultimate RACEWARS (XML do Map Editor) convertido para resource:
  959 props, 231 peds e 58 carros do show, com streaming local por raio.
- Preload do mapa inteiro (`/racewars preload` e botão no painel).
- Peds/veículos assentados no chão (`PlaceObjectOnGroundProperly` /
  `SetVehicleOnGroundProperly`); o painel usa o Z do solo ao capturar posição.
- Painel NUI admin: mapa, props, NPCs, carros do show, textos 3D, blips e
  lista de carros permitidos.
- Estado persistido em `data/state.json` com validação no servidor.
- 137 carros homologados (79 muscle + 58 potentes), gerados por
  `scripts/gen-racewars.py`; armados/blindados/Arena War ficam de fora.
- Ace `racewars.admin` (ou `admin`).
