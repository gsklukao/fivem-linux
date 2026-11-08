# Auditoria da base — 08/11/2026

- Escopo: 59 resources instalados em `/opt/fivem/server-data/resources` +
  `server.cfg`, `secrets.cfg`, `patches/`, `scripts/`, `migrations/`.
- Excluído: `web/build`, `node_modules`, `[cache]`, `dist` minificado (lido só
  via fonte/patch), `txData` logs/dumps, `locales`, `stream`, `packages/`,
  `backups/`, `/opt/fivem/artifacts`.
- Método: leitura estática + grep dirigido + verificação de patch aplicado +
  boot limpo (`systemctl restart fivem`) + `srv1_selftest` (79/79).
- Resultado: **0 achado Crítico**; 1 Alto (segredo exposto no console da
  auditoria), 2 Médios corrigidos, 3 Baixos (2 corrigidos, 1 aceito).

## Ação imediata do dono (A-01)

Durante a auditoria, um grep de verificação imprimiu no console da sessão o
`sv_licenseKey` e a senha do MariaDB do `secrets.cfg` (as linhas usam
`set chave "valor"`, não `chave=valor`, então o filtro de redação não pegou).
O arquivo **não** está no git e continua `600`, mas o valor saiu da máquina do
servidor para o transcript.

- Rotacionar o `sv_licenseKey` em <https://portal.cfx.re> e regravar em
  `secrets.cfg`.
- Trocar a senha do banco e regravar:
  `ALTER USER 'qbox'@'localhost' IDENTIFIED BY '<nova>';`
  `ALTER USER 'qbox'@'127.0.0.1' IDENTIFIED BY '<nova>';`
- Confirmar `exec secrets.cfg` no topo do `server.cfg` (feito, A-05) e
  `systemctl restart fivem`.

## Achados

| ID | Sev. | Achado | Evidência | Correção | Status |
|---|---|---|---|---|---|
| A-01 | Alto | License key e senha do banco impressos no console da auditoria | saída da sessão de auditoria | rotacionar no provedor + senha do banco | **aberto (dono)** |
| A-02 | Médio | Celular e inventário se sobrepõem: F2 abre inventário com celular aberto e F1 abre celular com inventário aberto (ambos com `SetNuiFocusKeepInput(true)`) | `npwd/dist/game/client/client.js` (`de()`), `ox_inventory/client.lua:775` (keybind) | patches `ox_inventory-f4q-ui-exclusiva` + `npwd-f4q-ui-exclusiva`; guarda no `srv1_hud` | **corrigido** |
| A-03 | Médio | Trava de digitação do npwd ficava presa ao fechar o celular com campo focado: personagem não anda nem com o celular fechado | `npwd/dist/game/client/cl_controls.lua:71-105` | reset em `npwd:disableControlActions(false)` e `onResourceStop` (patch f4q) | **corrigido** |
| A-04 | Baixo | `npwd/uploads` em `755` (fotos de jogador legíveis por qualquer usuário local) | `stat` do diretório | `chmod 750` (dono `fivem`, grupo `fivemadm`) | **corrigido** |
| A-05 | Baixo | `exec secrets.cfg` no fim do cfg; resource que lê convar no load podia subir antes do segredo | `server.cfg:334` (antes) | `exec secrets.cfg` movido para a linha 10, antes de endpoints/ensures | **corrigido** |
| A-06 | Baixo | Modo coords do painel admin abre com `SetNuiFocusKeepInput(true)`; F2 pode abrir o inventário por cima | `mri_Qadmin/client/coords.lua:97-98` | não corrigido: ferramenta de admin, sem dado de jogador na tela | **aceito** |
| A-07 | Info | Morte/parada/IML é client-authoritative no `qbx_medical` (cliente decide `skipDeath`/`giveUp`) | `qbx_medical/client/dead.lua:123`, `client/laststand.lua:73-85` | upstream; sem impacto em dado, só gameplay | **aceito** |
| A-08 | Baixo | Usuário `qbox` do MariaDB tem `ALL PRIVILEGES` no schema `qbox` | `SHOW GRANTS` | separar usuário de runtime (DML) de migração (DDL) exige mexer nos `CREATE TABLE IF NOT EXISTS` de boot | **aceito** |
| A-09 | Info | `sv_lan false` (necessário para o txAdmin ver identifiers) e servidor listado no browser; WAN fechada | `server.cfg:19`, `nftables.conf:41-79` | nenhuma: 30120/40120 só em `lan1`/`tailscale0` | **ok** |
| A-10 | Info | Patches `npwd-f4j3`/`f4j4` com linhas antigas (foto por screenshot) ausentes | `dist/html/srv1-instagram.js`, `dist/game/client/srv1_whatsapp.lua` | esperado: `f4j5` trocou a foto pela câmera do npwd | **ok** |

## Itens verificados e OK

- **Segredos**: `secrets.cfg` `600` e fora do git; `txData/admins.json` `640`;
  repo público sem license/senha/webhook hardcoded (`git grep`).
- **Rede**: `nftables` input `policy drop`; 30120 (TCP/UDP) e 40120 só em
  `lan1`/`tailscale0`; regras `wan0` comentadas; MariaDB em `127.0.0.1:3306`.
- **Boot/config**: `sv_scriptHookAllowed false`, 32 slots, artefato 38055,
  `onesync` ativo; boot sem `Access denied`, selftest 79/79.
- **Permissões (F4l1/F4l2)**: ACEs `resource.ox_lib` presentes, grupos
  `Dono_Z5`…`Suporte_Z1` com 119/101/51/45/26 permissões, `AceMaster=false`,
  master e personagem no `god`; `coord_Z3`/`mod_Z2`/`support_Z1` sem
  `admin`/`command`.
- **Cliente→servidor (locais)**: `srv1_instagram`/`srv1_whatsapp` derivam
  `citizenid` do `qbx_core` (nunca confiam no cliente), validam `req.id`,
  aplicam throttle por ação, limitam texto e só aceitam imagem de
  `r2/i.fivemanage.com`; `srv1_ilegal` valida job, revelação e distância;
  `srv1_garagem` exige admin de plantão e está desligado por config
  (`AdminCommands=false`).
- **SQL**: queries dos locais usam `?` (sem concatenação de valor); prefixo de
  tabela é constante (`srv1_ig_`/`srv1_wa_`).
- **Patches**: 41 patches conferidos contra o instalado; todos aplicados
  (A-10 é supersessão esperada).
- **NUI**: `illenium-appearance`, `qbx_idcard`, `mri_Qadmin` (painel),
  `srv1_deathscreen` usam `KeepInput(false)`; a tela de morte fecha celular e
  inventário e desliga o target (`srv1_deathscreen/client/main.lua:75-90`).

## Pendências

1. Rotacionar license key e senha do banco (A-01).
2. Teste em jogo: rádio mudo, F2/F1 sem sobreposição, andar após fechar o
   celular com campo focado.
3. Fase 2 de UI: broker `srv1_ui` (claim/release) para as UIs restantes
   (painel admin coords, menu do HUD, futuras).
4. Reavaliar A-08 se o servidor sair da bancada (separar usuário de migração).
