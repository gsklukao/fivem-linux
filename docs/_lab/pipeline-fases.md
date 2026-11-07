# Pipeline das fases — o gate (implementar → testar → jogador valida → OK)

Regra combinada: **uma fase por vez**. Nenhuma fase nova começa sem o **OK do
jogador** na fase anterior. Este documento é o roteiro e o registro.

## 1. Os cinco portões

| # | Portão | Quem faz | Como |
|---|---|---|---|
| 1 | **Implementar** | agente | recurso baixado com SHA-256, `ensure` na ordem certa, migration aplicada, patch documentado |
| 2 | **Boot limpo** | agente | `fivem restart -y` → 0 `SCRIPT ERROR` / `Access denied` |
| 3 | **Teste automático** | agente | `scripts/fase-check.sh <fase>` → selftest **50/50**, banco OK |
| 4 | **Teste do jogador** | jogador | checklist da fase no jogo (login, item, UI, persistência) |
| 5 | **OK + commit** | jogador + agente | commit `feat(f4x): ... aceito no teste` e só então a próxima fase |

Se o portão 4 falhar, volta ao portão 1 com o erro reproduzido — e o erro vira
entrada em `docs/_lab/f4x-*.md` §"erros".

## 2. O check automático

```bash
cd $HOME/FIVEM
./scripts/fase-check.sh f4c
```

Lê (não altera nada):

- **SERVIDOR** — serviço ativo, quantos resources subiram, porta 30120;
- **BOOT** — `SCRIPT ERROR`/`Access denied` desde o último start, itens do
  `ox_inventory` carregados;
- **SELFTEST** — o resource `srv1_selftest` roda no fim de cada boot e imprime
  `[SELFTEST] OK/FALHA` para recursos, exports, itens e tabelas;
- **BANCO** — conexão e contagens (personagens, veículos, skins);
- **GIT** — último commit e se a árvore está limpa.

Veredito `0` = pronto para o teste do jogador; `1` = bloqueado.

Rodar o selftest de novo sem reiniciar (console do txAdmin):

```
srv1_selftest
```

## 3. Estado das fases

| Fase | Escopo | Gate 1-3 | Teste do jogador | OK |
|---|---|---|---|---|
| F4 | Qbox + MariaDB + ox_inventory + spawn | ✅ | ✅ | ✅ |
| F4b | Aparência/roupas (`illenium-appearance`) | ✅ | ✅ | ✅ |
| F4c | Documentos: ID/CNH (`qbx_idcard` + `qbx_cityhall`) | ✅ 50/50 | ✅ aceito 01/11/2026 | ✅ |
| F4d | Polícia, ficha, multas (`qbx_police` + `qbx_evidence`) | ✅ 50/50 | 🔨 em andamento | ⏳ |
| F4e | Banco (UI/ATM) — sem resource oficial no Qbox | — | — | — |
| F4f | Veículos: garagem, loja, chave | ✅ 50/50 | 🔨 garagem+loja+chaves instaladas | ⏳ |
| F4g | Casas (`qbx_properties` + `qbx_spawn`) | — | — | — |
| F4h | HUD + radial (`srv1_hud` + `qbx_radialmenu`) | — | — | — |

## 4. Checklist do portão 4 por fase

### F4c — documentos (✅ aceita em 01/11/2026)

1. logar com o personagem que já existe;
2. `TAB` → conferir se `Carteira de Identidade` e `Carteira Nacional de
   Habilitacao` aparecem (personagens antigos recebem na prefeitura);
3. ir à **Prefeitura** (blip em frente ao City Hall, `-265.0, -963.6, 31.2`) e
   pedir os documentos que faltarem;
4. usar o item → a carteira abre com foto, nome, nascimento, nacionalidade e CID;
5. **cortar o cabelo**, usar o item de novo → a foto tem que refletir o corte;
6. mostrar para outro jogador (perto, < 3 m) → ele vê a mesma carteira;
7. relogar → os documentos continuam no inventário;
8. criar um personagem **novo** → nasce com celular + RG + passaporte e **sem** CNH (a CNH sai na prefeitura).

### F4d — polícia/ficha/multas (atual)

1. `/setjob <id> police 4` (admin) e ir à delegacia;
2. dar voz de prisão, aplicar multa em outro personagem;
3. conferir `metadata.criminalrecord` no banco e o registro na ficha;
4. `/grantlicense <id> weapon` → depois pedir o porte na prefeitura.

### F4f — veículos

**Parte 1 (garagem) — feito:** `qbx_garages` 1.1.4 instalado. **Parte 2 (loja e
chaves) — instalada:** `qbx_vehicleshop` + `qbx_vehiclekeys`, `doorsLocked=true`.
`/darcarro` fica desligado em produção (`Config.AdminCommands = false`). Ver
[`f4f-garagens.md`](f4f-garagens.md).

1. ~~guardar/retirar na garagem~~ ✅ (Sultan `TST0001` na `pillboxgarage`);
2. comprar um carro na loja (`qbx_vehicleshop`) → `player_vehicles` ganha linha
   com placa única;
3. chave (`qbx_vehiclekeys`): trancar/destrancar e dar a chave para outro jogador.

## 5. Por que o gate existe

- Recurso de terceiro entra com os poderes do servidor: o portão 3 pega item
  faltando, export inexistente e ordem de `ensure` errada **antes** de virar
  bug na mão do jogador.
- O portão 4 é o único que valida o que o banco não mostra: UI, câmera, NUI,
  foto do documento, animação.
- O commit no portão 5 dá o ponto de retorno: se a fase seguinte quebrar, o
  `git revert` volta para o último estado aceito.
