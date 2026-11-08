# `/adm` não abre mais: painel inacessível depois de desligar `AceMaster`

- Data: 2026-11-07
- Fase/resource: f4l / mri_Qadmin 1.42.1 (painel `/adm`)
- Sintoma: depois de mexer na aba **Config** do painel, o `/adm` passou a não
  fazer nada — nem erro no F8, nem NUI. O servidor continuou normal; nenhum
  resource caiu (não há `Stopping resource mri_Qadmin` no log do FXServer).
  O log do próprio painel guarda a ação:

  ```
  mri_qadmin_logs id=81  2026-11-07 23:44:38  server  debug
  Config AceMaster atualizada de 'true' para 'false', por: LazyFrog3705
  ```

  e a tabela de settings confirma: `mri_qadmin_settings` →
  `AceMaster = false` (persistido no banco, sobrevive a restart).
- Causa: o dono tinha **só** o caminho do ACE para entrar. O `HasPerms` libera
  o painel por três vias (`server/utils.lua:92`):
  1. ACE `qadmin.master` (tabela `mri_qadmin_masters`);
  2. ACE `admin`/`god` **se** `Config.AceMaster ~= false`;
  3. grupo do painel (`mri.group.<id>` com `qadmin.open`).

  Na hora do toggle as vias 1 e 3 estavam vazias — `mri_qadmin_masters` sem
  linha e `mri_qadmin_character_groups` sem vínculo (a migration 004 só rodou
  às 23:51). Com `AceMaster = false` o `HasPerms` do `/adm` deu `false`, o
  `CheckPerms` barrou e o server nunca disparou
  `mri_Qadmin:client:SetupPanel` — o client fica sem painel, então o comando
  parece "morto" (`server/commands.lua:53-58`).
- Correção: reinserir o dono nas vias que não dependem do `AceMaster`:
  - `INSERT IGNORE INTO mri_qadmin_masters (license) VALUES ('license2:03f4…dc19');`
  - personagem no grupo `god` (`mri_qadmin_character_groups`), via
    `scripts/migrations/005-qadmin-niveis-z.sql`;
  - `restart mri_Qadmin` (no console do txAdmin — o FIFO `/run/fivem/stdin`
    vai para o txAdmin, não para o FXServer) para o `GrantMaster` aplicar
    `identifier.license2:… → qadmin.master` e o `qadmin.open`.
- Como evitar:
  - `Config.AceMaster` deve ficar **`false`**. Com `true`, todo mundo com ACE
    `admin`/`god` vira master do painel — e o grupo `Admin_Z4` está ligado a
    `group.admin`, ou seja, um admin Z4 poderia editar grupos/permissões e se
    promover a `Dono_Z5`. O acesso total do dono vem da linha em
    `mri_qadmin_masters`, que não abre essa porta.
  - Quem entra em `mri_qadmin_masters` sempre tem uma via independente de
    config: `mri_qadmin_masters` → `qadmin.master` → bypass total.
  - `Config.FirstMasterClaim` fica `false` de propósito (senão o primeiro
    `admin` que abrisse o painel viraria master). O preço é que, se a linha de
    master for apagada e ninguém estiver em grupo, a recuperação é por SQL —
    procedimento em `docs/_lab/f4l1-grupos-staff.md` §6.
- Fonte: `server/utils.lua:92` (`HasPerms`), `server/permissions.lua:793-798`
  (`GrantMaster` no load), `server/commands.lua:53-58` (`/adm`).
