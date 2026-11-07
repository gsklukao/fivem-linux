# `qbx_radialmenu` v0.1.0 estoura no load com o `qbx_core` 1.24.1

- Data: 2026-11-01
- Fase/resource: f4h / qbx_radialmenu
- Sintoma: o resource sobe (`Started resource qbx_radialmenu`) mas o log traz
  ```
  [qbx_radialmenu] [WARN] This resource is still using the deprecated qbx_core utils!
  SCRIPT ERROR: @qbx_core/modules/utils.lua:10: nil
      no file '@qbx_radialmenu/modules/lib.lua'
      no file '@qbx_radialmenu/modules/lib/init.lua'
  ```
  e o menu radial fica sem as funções do core.
- Causa: o **release `v0.1.0`** é anterior ao refactor de locale/lib. O
  `fxmanifest.lua` dele carrega `@qbx_core/shared/locale.lua` +
  `locales/*.lua`, e o `@qbx_core/modules/utils.lua:1-10` (módulo deprecado)
  faz `require 'modules.lib'` esperando um `modules/lib.lua` **do próprio
  resource**, que só passou a existir no `main`.
- Correção: instalar o **`main`** do `qbx_radialmenu` (pós-`v0.1.0`), que usa
  `ox_lib 'locale'` + `@qbx_core/modules/lib.lua`. Patch de locale em
  `patches/qbx_radialmenu-f4h-locale.patch` (`locales/pt-br.json`). O zip
  `v0.1.0` continua em `/opt/fivem/packages/qbx_radialmenu.zip` só como
  histórico — não usar.
- Como evitar: release antigo de resource do Qbox contra `qbx_core` novo =
  conferir se o manifest ainda usa `shared/locale.lua`. Se usar, é código de
  antes do refactor; preferir o `main` (ou patch equivalente).
- Fonte: `docs/_lab/f4h-hud-radial.md`, `patches/qbx_radialmenu-f4h-locale.patch`
