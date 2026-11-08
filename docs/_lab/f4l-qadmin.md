# F4l — Painel de administração `mri_Qadmin`

**Status:** ✅ instalado em bancada (falta abrir o painel no jogo com o dono)
**Data:** 06/11/2026
**Recurso:** `[standalone]/mri_Qadmin` **1.42.1** (`mri-Qbox-Brasil/mri_Qadmin`
@ `87a0587`, pacote `packages/mri_Qadmin-1.42.1.tar.gz`)
**Licença:** CC BY-NC-SA 4.0 — uso **não comercial**. Se o servidor virar
pago/monetizado, esse resource tem de sair ou ser substituído.
**Patches:** `patches/mri_Qadmin-f4l-config.patch`

---

## 1. Por que ele

Pedido: "recurso de MRI pra gerir o servidor". MRI é uma **distro completa** de
Qbox BR (instalador próprio, baixa artefato + banco + receita). Não se "insere"
a distro num servidor que já existe — o que faz sentido aqui é o resource
**`mri_Qadmin`**, que é público, standalone e cobre o que faltava: painel de
jogadores, veículos, itens, grupos/ACE, logs com webhook, mapa ao vivo, dev mode
e navegador de resources. Ver `docs/DECISOES/ADR-005-painel-admin-mri-qadmin.md`.

## 2. Dependências (todas já no servidor)

| Precisa | Temos |
|---|---|
| `ox_lib`, `oxmysql` | sim (`fxmanifest` declara `dependencies`) |
| `qbx_core` | sim — chama `exports['qb-core']:GetCoreObject()` no load |
| `ox_inventory` | sim — detectado sozinho (`Config.Inventory` automático) |
| `qbx_vehicleshop` | sim — usado por `Config.Dealership = "mri"` (estoque) |
| combustível | **não há** resource de fuel → ver §4 |

## 3. Instalação feita

```bash
git clone --depth 1 https://github.com/mri-Qbox-Brasil/mri_Qadmin   # 87a0587
cp -a mri_Qadmin "/opt/fivem/server-data/resources/[standalone]/mri_Qadmin"
chown -R fivem:fivemadm ".../mri_Qadmin"
```

`server.cfg` — bloco **F4l**, logo depois do `ensure qbx_core` (o resource
precisa do core e do inventário já de pé):

```cfg
ensure mri_Qadmin
```

Tabelas criadas sozinhas no start (`server/db.lua` executa o `database.sql`):
`mri_qadmin_groups`, `_group_permissions`, `_known_permissions`,
`_character_groups`, `_masters`, `_chat`, `_settings`, `_actions`, `_logs`,
`_wall_colors` e `player_warns`. Conferido no banco `qbox`.

### 3.1 Bug do artefato: `exports { }` do manifest não registra

O `fxmanifest` declara 17 exports no bloco `exports { }` e vários deles só
existem lá. No artefato 38055 esse bloco **não registrou nada**: `HasPerms`,
`CheckPerms`, `IsPlayerInPrincipal`, `GeneratePlate` (server) e `ToggleUI`,
`OpenUI`, `IsMenuVisible` (client) respondiam `No such export ... in resource
mri_Qadmin` para outro resource. O painel em si funciona (usa as funções
globais); o que quebra é a integração com outros resources.

`patches/mri_Qadmin-f4l-exports.patch` adiciona `server/srv1_exports.lua` e
`client/srv1_exports.lua` (registro explícito via `exports('nome', fn)`) e
carrega os dois no fim do `server_scripts`/`client_scripts`. `GetActions`
continua sem existir — bug upstream (o manifest declara, não há função); quem
precisa usa o callback `mri_Qadmin:callback:GetActions`.

Prova: check `mri_Qadmin: export HasPerms registrado` no selftest (71/71 depois
do patch, 70/71 antes).

## 4. Config alterada (só uma linha)

`patches/mri_Qadmin-f4l-config.patch`: `Config.Fuel` `"cdn-fuel"` → `"ox_fuel"`.
Não existe resource de combustível no servidor; `cdn-fuel`/`ps-fuel`/
`LegacyFuel` são chamados por **export** (`exports[Config.Fuel]:SetFuel`) e
estourariam ao spawnar/abastecer pelo painel. `ox_fuel` escreve no statebag
(`Entity(veh).state.fuel`), então funciona mesmo sem o script de combustível
instalado (só não há consumo real de gasolina — isso é outra fase).

Mantido `Config.Dealership = "mri"` (estoque via `qbx_vehicleshop`),
`Config.AceMaster = true`, `Config.SignalingProvider = "fivem-native"`.

## 5. Como acessar

| O quê | Como |
|---|---|
| Abrir o painel | `/adm` ou tecla **0** (keybind `mri:toogleAdmin`) |
| Noclip | `/nc` ou tecla **9** |
| Coordenadas | `/cds`, `/vec3`, `/vec4`, `/heading` |
| Master (primeiro acesso) | console: `setmaster <id>` — ou já é master quem tem ACE `admin`/`god` |
| Dar cargo de staff | `/staff <id> add admin\|coord\|mod\|support` (usa o grupo já semeado — ver `f4l1-grupos-staff.md`) |

O dono já está em `group.admin` (`add_principal` no fim do `server.cfg`), então
`Config.AceMaster = true` o torna **master** sem precisar de `setmaster`.

Os cargos de staff vêm em níveis `_Z1`..`_Z5` (`Suporte_Z1`, `Moderador_Z2`,
`Coordenacao_Z3`, `Admin_Z4`, `Dono_Z5`) com permissões separadas por segurança:
ver `docs/_lab/f4l1-grupos-staff.md`.

## 6. Limitações conhecidas

- **Mapa ao vivo** usa `Config.MapBaseUrl` externo
  (`https://assets.mriqbox.com.br/admin/map/`): servidor é LAN-only, então a
  aba abre sem tiles. Trocar para um CDN/base local se for usar.
- **Telas ao vivo (WebRTC)**: `fivem-native` funciona sem nada extra; o modo
  `websocket` exigiria `mri_Qsignaling` (porta 3002) que não temos.
- **Logs de outros resources** só aparecem no painel com o patch do
  `ox_lib/imports/logger/server.lua` + `set ox:logger "mri_Qadmin"`. Hoje os
  logs são os do próprio painel (ações de admin, ban, kick, dinheiro...).
- **Navegador de resources**: leitura em todos; **escrita** só no próprio
  `mri_Qadmin` ou com `add_filesystem_permission mri_Qadmin write <resource>`
  (uma linha por resource) — o padrão é não liberar.
- Licença **não comercial** (§topo).

## 7. Como testar

1. Entrar no jogo, `F8` limpo, abrir com **0** ou `/adm` → painel abre.
2. Aba **Jogadores**: aparecer você, com job/dinheiro/inventário.
3. Aba **Veículos**: spawnar um `adder` temporário; testar consertar/abastecer
   (é o caminho que usa `Config.Fuel`).
4. `/staff 1 add mod` e conferir no editor de grupos que o cargo aplica as
   permissões de moderação (sem dinheiro/emprego e sem comandos de console).
5. `/cds` copia vec3 da posição atual.
6. Aba **Recursos**: listar e reiniciar algum resource leve (ex.: `srv1_duty`).
