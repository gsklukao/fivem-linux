# Esqueleto de resource local do servidor

Ponto de partida para um resource **próprio** (não é cópia de resource de
terceiro — esse vai em `/opt/fivem/server-data/resources/[qbox]`, `[ox]` etc.,
com versão + SHA-256 em `packages/SHA256SUMS`).

## Como criar um resource novo

```bash
cd $HOME/FIVEM
cp -a templates/resources-local resources/local/srv1_meu_resource
```

1. Renomeie `name`, `description` e `provide` no `fxmanifest.lua` e troque o
   `<nome_do_resource>` nos três `.lua`.
2. Escreva o código em `client/main.lua` (só desenha/pede) e `server/main.lua`
   (decide tudo que envolve jogador). Regra: `docs/_lab/regra-cliente-servidor.md`.
3. Instale e suba:

   ```bash
   ./scripts/install-local.sh srv1_meu_resource
   fivem restart -y
   ```

4. Adicione o `ensure srv1_meu_resource` em `templates/server.cfg` **e** em
   `/opt/fivem/server-data/server.cfg` (na ordem de dependência).
5. Acrescente a checagem em `resources/local/srv1_selftest/server.lua`
   (`add('recurso srv1_meu_resource', ...)`) e rode
   `./scripts/fase-check.sh <fase>`.

## Estrutura

| Arquivo | Papel |
|---|---|
| `fxmanifest.lua` | manifesto (`@ox_lib/init.lua` + `shared/config.lua` primeiro) |
| `shared/config.lua` | `Config.Debug` e o ajuste fino (coordenada, distância, cor) |
| `client/main.lua` | desenho, prompt, pedido ao servidor |
| `server/main.lua` | validação de job/distância, export, persistência |
| `LICENSE` | MIT, créditos `servidor / XxKingxX` |

## Não duplique

`resources/local/<resource>/` é a **única** fonte de verdade. Não guarde cópia
do resource aqui dentro: cópia em `templates/` vira código velho (foi o que
aconteceu com o `srv1_jobblips` 1.2.0, removido em 01/11/2026 — backup em
`$HOME/cleanup-backup/2026-11-01/`).

## Créditos

Feito para o projeto **FiveM no Linux: do zero ao servidor em produção — by XxKingxX**
Licença: MIT
