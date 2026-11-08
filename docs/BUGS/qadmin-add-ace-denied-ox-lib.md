# Painel sem grupos: `Access denied for command add_ace` (principal é o `ox_lib`)

- Data: 2026-11-08
- Fase/resource: f4l1 / `mri_Qadmin` 1.42.1 + `ox_lib` 3.41.0
- Sintoma: `/adm` só abria pelo ACE `admin`/`god`; cargos do painel
  (`support_Z1`…`admin_Z4`) não davam acesso a nada. No log, a cada boot:

  ```
  [cmd] Access denied for command add_ace.    (349x)
  [cmd] Access denied for command remove_ace. (600x)
  ```

  Nenhum ACE `mri.group.*`/`qadmin.master` era criado: o `GrantMaster` e o load
  dos grupos falhavam calados. O grupo do dono e o master só funcionariam com
  `AceMaster = true` (ACE `admin`), o que reabre o bypass do Z4.
- Causa: `mri_Qadmin` chama `lib.addAce`/`lib.addPrincipal`, mas o `lib` do
  ox_lib **não** carrega o módulo `acl` (não existe `ox_lib/imports/acl/`); o
  `__index` do `init.lua` cai no fallback `exports.ox_lib:...`, então o
  `ExecuteCommand` roda **dentro do resource `ox_lib`**, não do chamador. O ACE
  faltava em `resource.ox_lib`, e o grant em `resource.mri_Qadmin` (tentativa
  inicial) não tem efeito nenhum.
- Correção (`server.cfg`, **antes** de `ensure ox_lib`, pois o cfg é lido em
  ordem e o load já dispara os `add_ace`):

  ```cfg
  add_ace resource.ox_lib command.add_ace allow
  add_ace resource.ox_lib command.remove_ace allow
  add_ace resource.ox_lib command.add_principal allow
  add_ace resource.ox_lib command.remove_principal allow
  ```

  Verificado no boot seguinte: 0 `Access denied`; `IsPrincipalAceAllowed`
  confirma `mri.group.god`→`qadmin.open`/`qadmin.page.groups`,
  `admin_Z4`→`qadmin.open` (e **não** `page.groups`),
  `coord_Z3`/`mod_Z2`/`support_Z1`→`qadmin.open`, e
  `identifier.license2:…dc19`→`qadmin.master`.
- Como evitar:
  - Qualquer resource que use `lib.addAce`/`lib.addPrincipal` precisa do ACE em
    `resource.ox_lib` (documentação do ox_lib) e declarado antes do `ensure`.
  - Não conceder `resource.* command allow`: o mínimo são as quatro linhas
    acima; `command` no resource liberaria `exec`/`stop`.
  - Diagnóstico rápido: resource temporário que imprime
    `IsPrincipalAceAllowed('resource.ox_lib', 'command.add_ace')` depois do
    boot — foi assim que o principal real apareceu.
- Fonte: `ox_lib/init.lua:65-95` (fallback `export[index]`),
  `ox_lib/resource/acl/server.lua:14-47` (`ExecuteCommand`),
  `mri_Qadmin/server/permissions.lua:13-22,760-797`.
