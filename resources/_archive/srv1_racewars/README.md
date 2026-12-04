# srv1_racewars — mapa RaceWars LSIA + painel admin

Resource do evento **Ultimate RACEWARS [ALPHA]** (pantyshot / gta5-mods.com) em
LSIA. O original é um XML do **Map Editor**; aqui ele vira um resource FiveM:

| Conteúdo | Quantidade |
|---|---:|
| Props | 959 |
| Peds (com cenário) | 231 |
| Carros estáticos do show | 58 |
| Carros permitidos (muscle + potentes) | 137 |

O mapa é criado por **streaming local** (`CreateObject` / `CreatePed` /
`CreateVehicle` com `isNetwork=false`) dentro do raio configurado. Não é um
`.ymap`: assim os NPCs e os carros do car show também entram, e o admin pode
editar tudo ao vivo.

> **Licença do mapa:** o README original do pacote diz *"Don't duplicate or
> publish without my permission"*. Este resource é para uso no servidor. Se o
> repositório for público, os configs derivados (`props/peds/vehicles`) não
> devem ser publicados sem autorização do autor (pantyshot).

## Instalação

1. Copiar a pasta para `resources/[local]/srv1_racewars`.
2. No `server.cfg`:
   ```cfg
   ensure srv1_racewars
   add_ace group.admin racewars.admin allow
   ```
3. Reiniciar o servidor (ou `refresh; ensure srv1_racewars`).

Dependências: `ox_lib`; `screenshot-basic` é **opcional** (só para as miniaturas
dos props). Não usa banco (estado em `data/state.json`).

## Abrir o painel

| Comando | O que faz |
|---|---|
| `/racewars` ou **F6** | abre o painel (ACE `racewars.admin` ou `admin`) |
| `/racewars tp` | teleporta para o centro do evento |
| `/racewars preload` | liga/desliga o preload do mapa inteiro |
| `/racewars status` | mostra props/peds/carros carregados no chat |

Tecla **Esc** fecha o painel.

## Abas do painel

- **Mapa** — contadores, liga/desliga props/peds/carros, raios de streaming,
  orçamento por tick, preload, TP e reset.
- **Props** — galeria com miniatura dos 959 (ou visão em lista), busca,
  destaque 3D, TP, editar posição/modelo, remover/restaurar, adicionar e
  **duplicar**. A miniatura é gerada no jogo via `screenshot-basic` e cacheada
  na sessão.
- **NPCs** — os 231 peds do mapa + NPCs adicionados; editar modelo, cenário,
  heading e posição.
- **Carros do show** — os 58 carros estáticos do mapa; mesma edição.
- **Textos 3D** — rótulos flutuantes (texto, alcance, tamanho, cor).
- **Blips** — label, sprite, cor, escala e posição.
- **Permitidos** — os 137 carros homologados para a arrancada (filtro muscle /
  potente / street / pro) com botão de spawn para teste.

## Duplicar e posicionar prop

1. Abra **Props** e clique em **Duplicar** no card do prop (ou **Adicionar prop**
   e informe o modelo).
2. O painel fecha e entra o **modo colocação**: a cópia fica semitransparente e
   segue a mira.
3. Mire no chão/objeto, gire com **Q/E** e confirme com **Enter**.
4. **Backspace** cancela. Ao confirmar, o prop é salvo em `data/state.json` e
   passa a valer para todos.

A cópia é local até o Enter; o servidor só grava depois da confirmação. Não há
undo ainda — para desfazer, remova/restaure pela lista.

## Como o estado funciona

O `server/state.lua` guarda overrides, removidos, itens adicionados, blips e
textos em `data/state.json`. O servidor valida tudo e transmite o estado para
todos os clientes; o cliente só desenha. O arquivo é runtime e não vai para o
git. Para voltar ao padrão, use **Resetar estado** na aba Mapa.

## Limitações

- Sem LOD de mapa: é um evento local, não um mapa global. O raio padrão é 400 m
  (cobre todo o XML; o mais distante fica a ~394 m do centro).
- 1.248 entidades locais no auge. O preload cria tudo de uma vez; use para
  conferência e desligue depois.
- O blip/texto padrão fica no centro; ajuste no painel.
- A lista de carros é gerada de `vehicles.json` + `vehicleHandlings.json`:
  HP é estimativa (`InitialDriveForce * Mass * 0.67`), não dyno.
- Miniaturas: cada captura muda a câmera por ~0,3 s (painel cobre a tela) e
  exige `screenshot-basic`; sem ele, o card mostra a sigla do modelo.
- Edição de prop ainda não tem escala nem gizmo de arrastar; a colocação usa a
  mira + Q/E + Enter.

## Regerar os configs

```bash
python3 scripts/gen-racewars.py            # usa cache em packages/gta-data
python3 scripts/gen-racewars.py --refresh  # baixa as bases de novo
```

Isso reescreve `config/props.lua`, `peds.lua`, `vehicles.lua`, `cars.lua`,
`venue.lua` e `CARROS.md`. Não editar esses arquivos à mão.

## Documentação

- `docs/_lab/f5m-racewars-mapa.md` — decisão, arquitetura e teste.
- `CARROS.md` — tabela completa dos 137 permitidos.
