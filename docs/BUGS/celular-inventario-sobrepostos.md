# Celular e inventário abertos ao mesmo tempo (F2 × F1)

- Data: 2026-11-08
- Fase/resource: F4q / `npwd` 3.15.1-beta.2 + `ox_inventory` 2.48.1
- Sintoma: com o celular aberto, `F2` abre o inventário por cima; com o
  inventário aberto, `F1` abre o celular por cima. As duas NUIs ficam
  sobrepostas e o foco alterna sem o jogador fechar uma delas.
- Causa: os dois resources abrem com `SetNuiFocus(true,true)` +
  `SetNuiFocusKeepInput(true)`. O `keepInput` é intencional (andar com o
  celular aberto), mas mantém os keybinds ativos: o comando de um resource
  dispara enquanto a NUI do outro está na frente
  (`npwd/dist/game/client/client.js` → `de()`;
  `ox_inventory/client.lua:775` → keybind `inv`).
- Correção:
  - `ox_inventory` não abre se `exports.npwd:isPhoneVisible()` e desabilita o
    celular (`exports.npwd:setPhoneDisabled(true)`) enquanto está aberto;
    ao fechar, reabilita se o jogador tem o item `phone`;
  - `npwd` reseta a trava de digitação no close/`onResourceStop`;
  - `srv1_hud` não abre o menu com celular visível ou inventário aberto.
  Patches `ox_inventory-f4q-ui-exclusiva` e `npwd-f4q-ui-exclusiva`.
- Como evitar:
  - Toda NUI que usa `SetNuiFocusKeepInput(true)` precisa de um dono único de
    foco (broker `srv1_ui`, fase 2) ou de checagem explícita do outro lado.
  - Não usar `setPhoneDisabled` como estado permanente: ele precisa ser
    recalculado no close (item `phone` presente ou não).
- Fonte: `docs/_lab/f4q-ui-exclusiva-e-radio.md`,
  `docs/AUDITORIA/2026-11-auditoria-base.md` (A-02/A-03).
