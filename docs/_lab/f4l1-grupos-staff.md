# F4l1 — Níveis de staff do painel (`_Z1`..`_Z5`)

- Data: 2026-11-08
- Resource: `mri_Qadmin` (painel `/adm`) + ACEs do `server.cfg`
- Migrations: `scripts/migrations/004-qadmin-grupos-staff.sql` (base),
  `005-qadmin-niveis-z.sql` (níveis)
- Patch: `patches/mri_Qadmin-f4l2-cargo-coord.patch` (cargo `coord` no `/staff`)

## 1. Problema

O painel tinha **um** grupo (`god`, todas as permissões) e o `/staff <id> add
<role>` criava `staff_admin`/`staff_mod`/`staff_support` **vazios** — só com
`qadmin.open`. Resultado: moderador e suporte abriam o painel e não viam nada.

No `server.cfg` só existia o ACE `group.admin` (dono + admin). `group.mod` e
`group.support` não existiam, então o `linked_principals` do painel apontava
para principals sem nenhum ACE. A tabela `mri_qadmin_group_permissions` também
não tinha `UNIQUE` (203 linhas para 119 permissões).

## 2. Modelo (depois)

| Nível | Grupo (painel) | `linked_principals` | ACE no `server.cfg` | Permissões |
|---|---|---|---|---|
| **Z5** | `god` (rótulo **Dono_Z5**) | `group.admin` | `admin` + `command` (deny `exec`, `stop`, `add_ace`, `add_principal`, `remove_*`) | 119 (todas) |
| **Z4** | `admin_Z4` | `group.admin` | idem | 101 |
| **Z3** | `coord_Z3` | `group.coord` | só denies | 51 |
| **Z2** | `mod_Z2` | `group.mod` | só denies | 45 |
| **Z1** | `support_Z1` | `group.support` | só denies | 26 |

Cada nível é **subconjunto** do de cima (`Z1 ⊂ Z2 ⊂ Z3 ⊂ Z4 ⊂ Z5`), conferido
por SQL na migration. Quem tem mais de um grupo soma as permissões (união).

O que muda em cada degrau:

- **Z1 Suporte**: reports, revive, bring/teleport até o jogador, staff chat,
  nomes/IDs, inventário (ver). Sem kick/ban.
- **Z2 Moderador**: + kick, warn, mute, freeze, spectate, cuffs, track, screen
  capture, clear chat, teleport variado, abrir porta-malas/bau. Sem dinheiro,
  emprego, banco, ban.
- **Z3 Coordenação**: + ban/unban, logs, identificadores, apagar report,
  `info_admin` (dinheiro/banco do jogador). Sem dinheiro, emprego, veículo,
  item.
- **Z4 Admin**: + economia (dar/remover dinheiro), empregos/gangs, veículos,
  itens/inventário, clima/hora, rádio, uniforms. **Sem** grupos, permissões,
  resources, settings, dev mode, terminal, apagar personagem, `give_money_all`.
- **Z5 Dono**: tudo + master bypass (grupos/permissões).

## 3. Segurança

- **Coordenador, moderador e suporte não têm `admin` nem `command`.** Os
  comandos do Qbox são `restricted = 'group.admin'` e muitos checam
  `IsPlayerAceAllowed(src,'admin')`; sem o ACE eles não herdam `/setjob`,
  `/car`, `/money`, `/tp`, `/optin`. A operação é **pelo painel**, que usa o
  namespace isolado `mri.group.<grupo>`.
- **Denies de console** em todos os grupos de staff (`exec`, `stop`, `quit`,
  `add_ace`, `add_principal`, `remove_ace`, `remove_principal`). Cinto de
  segurança: mesmo que alguém dê `command allow` ao grupo, esses não passam.
  `exec` é o mais crítico — carrega arquivo do disco no console.
- **Admin não mexe em permissões** (`page.groups`, `page.permissions`,
  `manage_settings` ficam no Z5).
- O dono é **master** por três caminhos: `Config.AceMaster = true` (ACE
  `admin`/`god`), a linha em `mri_qadmin_masters` e o personagem no grupo
  `god`.

## 4. Higiene das tabelas

As duas tabelas de vínculo do painel nasceram **sem `UNIQUE`**, então
`INSERT IGNORE` (usado pelo resource) duplicava linha:

- `mri_qadmin_group_permissions`: 203 linhas para 119 permissões → migration
  **004** deduplica e cria `uq_group_permission (group_id, permission)`;
- `mri_qadmin_character_groups`: vínculo personagem↔grupo duplicado → migration
  **005** deduplica e cria `uq_character_group (citizenid, group_id)`.

## 5. Por que o id do dono continua `god`

`SeedGodGroup()` roda a cada boot e faz `INSERT IGNORE` do grupo `god` **com
todas as permissões**. Se o id fosse renomeado para `dono_Z5`, o resource
recriaria um `god` de acesso total a cada restart — um grupo fantasma. Por
isso o id fica `god` e só o **rótulo** é `Dono_Z5`.

## 6. Aplicar / recarregar

```bash
mariadb qbox < $HOME/FIVEM/scripts/migrations/004-qadmin-grupos-staff.sql
mariadb qbox < $HOME/FIVEM/scripts/migrations/005-qadmin-niveis-z.sql
```

Depois, no console do txAdmin:

```
restart mri_Qadmin        # relê grupos/permissões e re-sincroniza quem está online
```

O `server.cfg` (ACEs de `group.coord`/`group.mod`/`group.support`) só vale no
**restart do servidor**.

## 7. Dar cargo

- Pelo painel: aba **Grupos** → escolher `support_Z1`/`mod_Z2`/`coord_Z3`/
  `admin_Z4` → adicionar o personagem.
- Pelo comando: `/staff <id> add support|mod|coord|admin`. O comando acha o
  grupo pelo `linked_principals` e remove os outros cargos de staff.
  (O cargo `coord` só existe no `/staff` por causa do patch `f4l2`.)

## 8. Como testar

1. `restart mri_Qadmin` e abrir `/adm` com o dono → aba **Grupos** mostra
   `Dono_Z5`, `Admin_Z4`, `Coordenacao_Z3`, `Moderador_Z2`, `Suporte_Z1` com
   119/101/51/45/26 permissões.
2. Dar `mod_Z2` a um segundo personagem: vê Jogadores/Reports/Staff Chat/Mapa;
   não vê Grupos/Permissões/Resources/Settings/Dev Mode/Terminal; não dá
   dinheiro, não muda emprego, não bane; `/setjob` e `/car` negam.
3. Dar `support_Z1`: vê ainda menos (sem kick/warn/mute/freeze).
4. Dar `coord_Z3`: ganha ban/unban e logs, continua sem dinheiro/emprego.
5. Dar `admin_Z4`: ganha economia/emprego/veículo e os comandos do Qbox, mas
   continua sem grupos/permissões/resources.

## 9. Pendências

- `qadmin.page.logs` está em Z5/Z4/Z3; se moderação precisar auditar, liberar
  no editor de grupos.
- O ACE `command` do `group.admin` continua amplo de propósito (admin do dia a
  dia). O que não é para admin está nos denies + no bloqueio de páginas.
