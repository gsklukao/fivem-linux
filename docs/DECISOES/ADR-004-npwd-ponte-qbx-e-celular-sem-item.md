# ADR-004 — NPWD com ponte `qbx` e celular fora do inventário

- Data: 2026-11-01
- Status: aceita
- Contexto: o celular `npwd` 3.16.0 tem ponte compilada própria para Qbox
  (`npwd:framework qbx`) que ajusta `players`/`citizenid`/`phone_number` em
  runtime, e opção de exigir o item `phone` (`PhoneAsItem`). Exigir o item
  hoje travaria todo personagem já criado (só personagem novo recebe
  `phone` do `starterItems` do core).
- Decisão: usar `set npwd:framework qbx` (sem editar o bloco `database` do
  `config.json`) e deixar `PhoneAsItem.enabled = false` — o celular abre por
  `F1`/`/phone` para todos. `defaultLanguage = pt` (a NUI não aceita `ptbr`)
  e Sentry desligado (servidor LAN-only).
- Consequência: ninguém fica sem celular, mas o item `phone` do inventário é
  decorativo até alguém implementar o export `HasPhone` **e** distribuir o
  item para os personagens existentes. Câmera e mensagem de voz seguem
  dependendo de token externo (Fivemanage), que não existe hoje.
- Onde: `server.cfg` (`set npwd:framework qbx`, `ensure screenshot-basic/
  pma-voice/npwd`), `patches/npwd-f4j-config.patch`,
  `docs/_lab/f4j-celular.md`
