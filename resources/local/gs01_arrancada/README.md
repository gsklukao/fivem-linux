# srv1_arrancada

Núcleo da arrancada para Qbox: evento, inscrição, chave, árvore, medição de tempo, pontos e
recordes. Versão **0.1.0**.

A pista (props, blips, markers) vem do [srv1_arrancada_maps](../srv1_arrancada_maps). Este
resource cuida da corrida em si e do banco.

## Instalação

```bash
scripts/install-local.sh srv1_arrancada
```

No `server.cfg`, **depois** do mapa:

```cfg
ensure srv1_arrancada_maps
ensure srv1_arrancada
```

Depende de `ox_lib`, `oxmysql`, `qbx_core`.

## Fluxo

```text
/arr criar lsia duel livre   (staff)
/arr abrir
/arr entrar                  (piloto, pelo menu /arr)
/arr fechar
/arr parear
/arr chamar                  (teleporta o par para o staging)
/arr iniciar                 (árvore + medição)
... resultado automático ...
```

## Comandos

| Comando | Quem | O que faz |
|---|---|---|
| `/arr` | todos | abre o menu do piloto |
| `/arr info` | todos | estado do evento |
| `/arr criar <pista> <modo> [classe]` | staff | cria evento |
| `/arr abrir` / `fechar` | staff | controla inscrição |
| `/arr parear` | staff | sorteia a chave |
| `/arr chamar` | staff | leva o par ao staging |
| `/arr iniciar` | staff | dispara a bateria |
| `/arr cancelar` | staff | aborta e devolve a bateria para a fila |
| `/arr chave` | staff | lista as baterias |
| `/arr ranking` | todos | pontuação geral |
| `/arr recordes [pista] [classe]` | todos | melhores tempos |

Permissão de staff: `add_ace group.admin srv1.arrancada allow`.

## Modos

- `solo` — cada inscrito corre sozinho; ranking por ET.
- `duel` — eliminatória 1×1; vencedor avança, bye automático.
- `test` — test & tune; sem pontos e sem recorde.

`dupla` e `campeonato` entram na próxima versão (a config já tem o espaço).

## Como o tempo é medido

O servidor é a autoridade:

1. Agenda o verde (`pre + âmbar × 3`).
2. Amostra a posição do piloto a cada 25 ms.
3. Interpola o instante em que o carro cruza a linha de largada e a de chegada.
4. Calcula **RT** (verde → saída), **ET** (saída → chegada) e **trap** (km/h no trecho final).
5. Saída antes do verde = **red light**; não cruzar a chegada = **DNF**; quem chega primeiro vence.

O cliente só desenha a contagem e o "GO". Ele não informa tempo nem reação.

## Banco (migration 006)

| Tabela | Uso |
|---|---|
| `srv1_drag_events` | evento (pista, modo, classe, status) |
| `srv1_drag_entries` | inscritos |
| `srv1_drag_runs` | baterias (ET, RT, trap, vencedor) |
| `srv1_drag_points` | pontos por evento |
| `srv1_drag_records` | recorde por pista/classe |

Aplicar: `mariadb qbox < scripts/migrations/006-arrancada-core.sql`.

## Limitações desta versão

- Painel NUI e NPCs ainda não (próxima etapa).
- Árvore é texto (PREPARE/GO), não semáforo gráfico.
- Sem aposta, sem dupla, sem campeonato.
- Categorias são só rótulo (`livre`, `street`, `pro`), sem vistoria de build.

## Próximo

- NUI do painel com imagens e o semáforo.
- NPC de bilheteria/vistoria.
- Apostas com escrow e ranking de temporada.
