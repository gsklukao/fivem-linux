# ADR-006 — HUD própria (`srv1_hud`) no lugar do `qbx_hud`

- Data: 2026-11-07
- Status: aceita
- Contexto: o `qbx_hud` v0.1.0 resolve o básico, mas a NUI dele é Vue 3 +
  Quasar + jQuery + FontAwesome **via CDN** (4 origens externas). Sem rede a
  HUD não renderiza; com rede, cada boot paga latência de CDN. O menu do
  resource também não expõe o que queremos (voz, rua/bairro, unidade,
  acento) e o visual é o padrão do Qbox.
- Decisão: manter o `qbx_hud` na pasta, **desativado**, e subir o
  `srv1_hud` (`resources/local/srv1_hud`) como HUD única: NUI vanilla, fontes
  `.woff2` locais, SVG inline, um `SendNUIMessage` por tick com dirty check.
  Os `.ytd` do minimapa (MIT) foram copiados para `stream/`. O metabolismo
  fica no `qbx_core` (patch `qbx_core-f4h-metabolismo-carencia.patch`), não
  no HUD: fome/sede zeram em 4h, 40 min de carência e dano a cada 4 min.
- Consequência: zero dependência externa e visual próprio; em troca, somos
  donos do código do HUD (bússola, minimapa e menu passam a ser nossos).
  Atualizar o `qbx_hud` deixa de ser necessário; se voltar, não subir os dois
  juntos (HUD duplicada).
- Onde: `resources/local/srv1_hud/`, `server.cfg` (`ensure srv1_hud`),
  `docs/_lab/f4h-hud-radial.md`, `patches/qbx_core-f4h-metabolismo-carencia.patch`.
