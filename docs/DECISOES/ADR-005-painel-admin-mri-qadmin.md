# ADR-005 — Painel de administração: `mri_Qadmin` em vez de desenvolver o nosso

- Data: 2026-11-06
- Status: aceita
- Contexto: o servidor não tinha **nenhum** painel de admin (só o txAdmin, que
  gerencia o processo, não o jogo). As opções eram (a) `qbx_adminmenu` do
  upstream Qbox, (b) o `mri_Qadmin` da MRI BRASIL, (c) escrever um
  `srv1_admin` do zero. O pedido veio como "recurso de MRI pra gerir o
  servidor"; a distro MRI completa é outro servidor (instalador baixa
  artefato + receita) e não se mistura com o que já está no ar.
- Decisão: instalar o **`mri_Qadmin` 1.42.1** (repositório público, licença
  CC BY-NC-SA 4.0) como resource standalone em `[standalone]`. Um único ajuste
  de config: `Config.Fuel = "ox_fuel"` (não há script de combustível no
  servidor e os outros valores chamam export inexistente).
- Consequência: ganhamos painel completo (jogadores, veículos, itens, grupos
  por ACE, logs com webhook, mapa ao vivo, dev mode, navegador de resources)
  sem escrever código. Em troca: (1) **licença não comercial** — se o projeto
  for monetizado, esse resource precisa sair; (2) mapa ao vivo depende de CDN
  externo (servidor é LAN-only, aba fica sem tiles); (3) logs de outros
  resources exigem patch no `ox_lib` (logger) — não aplicado; (4) o
  `qbx_adminmenu` que já vem no ecossistema Qbox fica redundante e não deve ser
  instalado junto (dois painéis disputando ACE/keybind).
- Onde: `resources/[standalone]/mri_Qadmin`, `server.cfg` (bloco F4l),
  `patches/mri_Qadmin-f4l-config.patch`, `docs/_lab/f4l-qadmin.md`
