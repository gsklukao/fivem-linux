# F4l1 — Grupos de staff do painel por nível de segurança

- Data: 2026-11-07
- Resource: `mri_Qadmin` (painel `/adm`) + ACEs do `server.cfg`
- Migration: `scripts/migrations/004-qadmin-grupos-staff.sql`

## 1. Problema

O painel tinha **um** grupo (`god`, todas as 119 permissões) e o `/staff <id> add
<role>` criava `staff_admin`/`staff_mod`/`staff_support` **vazios** — só com
`qadmin.open`. Resultado: moderador e suporte abriam o painel e não viam nada.

No `server.cfg` só existia o ACE `group.admin` (dono + admin). `group.mod` e
`group.support` não existiam, então o `linked_principals` do painel apontava
para principals sem nenhum ACE.

## 2. Modelo (depois)

| Grupo do painel | `linked_principals` | ACE no `server.cfg` | Pode |
|---|---|---|---|
| `god` | `group.admin` | `admin` + `command` (deny em `exec`, `add_ace`, `add_principal`, `remove_*`) | tudo (dono) |
| `staff_admin` | `group.admin` | idem acima | operação: moderação, dinheiro, emprego, veículo, itens, logs, mapa/telas. **Não**: grupos, permissões, resources, ajustes, dev mode, terminal, apagar personagem, `give_money_all` |
| `staff_mod` | `group.mod` | só denies (sem `admin`/`command`) | moderação: kick, warn, mute, freeze, spectate, cuffs, reports, revive, teleport, inventário (ver/abrir), chat staff. **Não**: dinheiro, emprego/gangue, banco, ban/unban, identificadores, comandos de console/Qbox |
| `staff_support` | `group.support` | só denies (sem `admin`/`command`) | atendimento: reports, revive, bring/teleport até o jogador, staff chat, nomes/IDs, inventário (ver). **Não**: kick/ban, dinheiro, emprego, identificadores |

Contagem no banco: `god` 119 · `staff_admin` 101 · `staff_mod` 45 ·
`staff_support` 26 permissões.

Pontos de segurança:

- **Moderador/suporte não têm `admin` nem `command`.** Os comandos do Qbox são
  registrados com `restricted = 'group.admin'` e muitos checam
  `IsPlayerAceAllowed(src,'admin')`; sem o ACE eles não herdam `/setjob`,
  `/car`, `/money`, `/tp`, `/optin`. A operação deles é **pelo painel**, que
  usa o namespace isolado `mri.group.<grupo>`.
- **Denies de console** em todos os grupos de staff (`exec`, `stop`, `quit`,
  `add_ace`, `add_principal`, `remove_ace`, `remove_principal`). São cinto de
  segurança: mesmo que alguém dê `command allow` ao grupo, esses não passam.
  `exec` é o mais crítico — carrega arquivo do disco no console.
- **Admin não mexe em permissões.** `staff_admin` não tem `page.groups`,
  `page.permissions` nem `manage_settings`; quem dá cargo é o dono (master).
- O dono continua **master** por dois caminhos: `Config.AceMaster = true`
  (quem tem ACE `admin`/`god`) e a linha em `mri_qadmin_masters` que a migration
  insere (seguro se `AceMaster` for desligado um dia).

## 3. O que a migration faz

1. **Higiene da tabela**: `mri_qadmin_group_permissions` não tinha `UNIQUE` e o
   `god` acumulou 203 linhas para 119 permissões. Deduplica e cria
   `uq_group_permission (group_id, permission)`.
2. Cria/atualiza os três grupos de staff (rótulo, descrição e
   `linked_principals`).
3. Substitui o conjunto de permissões de cada grupo (idempotente).
4. Insere o dono em `mri_qadmin_masters` (`license2:03f4…dc19`).

Backup antes de aplicar: `mysqldump qbox mri_qadmin_groups
mri_qadmin_group_permissions mri_qadmin_masters`.

## 4. Aplicar / recarregar

```bash
mariadb qbox < $HOME/FIVEM/scripts/migrations/004-qadmin-grupos-staff.sql
```

Depois, no console do txAdmin:

```
restart mri_Qadmin        # relê grupos/permissões do banco e reaplica os ACEs
```

O `server.cfg` (ACEs de `group.mod`/`group.support`) só vale no **restart do
servidor**. O `restart mri_Qadmin` já re-sincroniza quem está online (o resource
reaplica os principals ~1 s depois de subir), então não precisa reconectar.

## 5. Dar cargo

- Pelo painel: aba **Grupos** → escolher `staff_mod`/`staff_support`/`staff_admin`
  → adicionar o personagem.
- Pelo comando: `/staff <id> add mod|support|admin`. O comando reaproveita o
  grupo já existente (`FindGroupLinkedTo`), então as permissões do §2 valem.

Ao promover, o painel adiciona o principal do cargo (`group.mod`, etc.) ao
personagem; o ACE correspondente vem do `server.cfg`.

## 6. Como testar

1. `restart mri_Qadmin` e abrir `/adm` com o dono → aba **Grupos** mostra os
   quatro grupos e a contagem de permissões do §2.
2. Dar `staff_mod` a um segundo personagem; abrir o painel com ele:
   - vê Jogadores/Reports/Staff Chat/Mapa;
   - **não** vê Grupos, Permissões, Resources, Settings, Dev Mode, Terminal;
   - **não** consegue dar dinheiro, mudar emprego nem banir;
   - no jogo, `/setjob` e `/car` respondem sem permissão (sem ACE `admin`).
3. Dar `staff_support`: vê ainda menos (sem kick/warn/mute/freeze).
4. Promover o mesmo personagem a `staff_admin`: ganha dinheiro/emprego/veículo
   e os comandos do Qbox, mas continua sem grupos/permissões/resources.

## 7. Pendências

- O painel não tem "herança" entre grupos: quem é `staff_mod` **e**
  `staff_support` soma as permissões (união), o que é o esperado.
- `qadmin.page.logs` ficou só em `god`/`staff_admin`. Se moderação precisar
  auditar, liberar no editor de grupos.
- O ACE `command` do `group.admin` continua amplo de propósito (admin do dia a
  dia). O que não é para admin está nos denies + no bloqueio de páginas.
