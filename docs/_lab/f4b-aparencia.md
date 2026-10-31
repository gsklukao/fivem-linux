# F4b — Aparência e roupas (`illenium-appearance`)

**Status:** instalado e no boot limpo (31/10/2026 18:49). Falta o teste no cliente
(criar personagem novo e cortar cabelo numa loja).

## 1. Por que este resource

O `qbx_core` **já espera** um resource de aparência: ele chama
`exports['illenium-appearance']:setPedAppearance(ped, skin)` no preview do
multichar e lê a tabela `playerskins` para saber modelo e skin do personagem.
Sem esse resource:

- ninguém grava `playerskins` → `getPreviewPedData` devolve `nil`;
- o preview cai em `randomPed()`, que **sorteia** homem/mulher (foi a causa do
  personagem masculino com corpo/roupa feminina, §11.13 da F4);
- não existe loja de roupa, barbearia, tatuagem nem troca de aparência.

## 2. Proveniência

| Item | Valor |
|---|---|
| Origem | `iLLeniumStudios/illenium-appearance` (não o fork `thelindat`) |
| Versão | **v5.7.0** (tag → commit `1b003ec169`) |
| Pacote | `/opt/fivem/packages/illenium-appearance-v5.7.0.tar.gz` (211 KB) |
| SHA-256 | `fb6236f47d25676fe8e3eaded143cb7d1959eda7417aa10eb34a1042f8b241f6` |
| Registro | linha nova em `packages/SHA256SUMS` (`sha256sum -c` OK) |
| Instalado em | `resources/[illenium]/illenium-appearance` (1,3 MB) |
| Licença | MIT |

Download feito pela API do GitHub (tarball da tag), conferido com
`sha256sum -c` **antes** de extrair — mesma regra dos outros recursos da F4.

## 3. Dependências

`ox_lib`, `oxmysql` e o framework (`qb-core`/`qbx_core`). O `web/dist` já vem
compilado no repositório, então **não** precisa de Node/bun para buildar.

## 4. Ordem no `server.cfg` (a pegadinha)

```cfg
setr illenium-appearance:locale "pt-BR"

ensure qbx_core
ensure qbx_vehicles

ensure illenium-appearance
```

O resource abre com `local QBCore = exports["qb-core"]:GetCoreObject()` no load.
O `qbx_core` registra esse export no *bridge* (`bridge/qb/shared/export-function.lua`
→ `__cfx_export_qb-core_*`), mas **só depois que ele próprio inicia**. Subir o
`illenium-appearance` antes do `qbx_core` gera:

```text
[script:illenium-appe] SCRIPT ERROR: @illenium-appearance/server/framework/qb/main.lua:3:
No such export GetCoreObject in resource qb-core
```

Por isso ele fica **depois** do core (o inverso do que a intuição sugere: o
`qbx_core` só usa o export de aparência em runtime, no login — não no boot).

## 5. Banco (migration 002)

`mariadb qbox < scripts/migrations/002-illenium-appearance.sql`

| Tabela | Uso |
|---|---|
| `playerskins` | skin ativa por personagem (já existia desde a 001; esquema compatível) |
| `player_outfits` | outfits salvos pelo jogador |
| `player_outfit_codes` | códigos de compartilhamento de outfit |
| `management_outfits` | uniformes de job/gang |

Backup do banco antes: `fivem db backup` → `/opt/fivem/backups/db/qbox-20261031-184713.sql.gz`.

## 6. Configuração usada

Padrão do resource, com duas decisões:

- `Config.UseTarget = false` — o `ox_target` existe, mas ligar target muda o
  fluxo de todas as lojas; fica para quando houver lojas posicionadas.
- `Config.UseRadialMenu = false` / `UseOxRadial = false` — não há `qb-radialmenu`
  nem radial configurado (o `ox_lib` tem radial, mas sem menu de aparência).
- Locale `pt-BR` por convar (`setr illenium-appearance:locale`), não por arquivo.

Custos padrão: roupa/barbearia/tatuagem/cirurgia = **100** cada (dá para zerar
em `shared/config.lua` se o servidor não for cobrar).

## 7. Patch local (1 linha)

`fxmanifest.lua`: `version "main"` → `version "5.7.0"`. O `ox_lib` avisava
`Unable to determine current resource version` porque a tag não traz semver no
manifest; com o valor fixo o aviso some e a versão fica rastreável no boot.

## 8. Integração com o `qbx_core` (o que muda no fluxo)

| Evento | Quem trata | Efeito |
|---|---|---|
| `QBCore:Client:OnPlayerLoaded` | `illenium-appearance` | `InitAppearance()` aplica a skin salva em `playerskins` |
| `qb-clothes:client:CreateFirstCharacter` | `illenium-appearance` | abre o criador de personagem com o **gênero escolhido** |
| preview do multichar | `qbx_core` → `setPedAppearance` | mostra o personagem real, não um ped sorteado |
| `qbx_core/client/character.lua` | `setPedModelByGender` (patch F4) | fica só como rede de segurança quando não há skin salva |

O `unhidePed()` do patch da F4 passou a **não** aplicar
`SetPedDefaultComponentVariation` quando o `illenium-appearance` está rodando —
senão a "garantia de visibilidade" apagaria o outfit do jogador no spawn.

## 9. Como testar

1. F8 → `connect 192.168.1.1:30120`.
2. Personagem novo: o criador de aparência deve abrir **já no gênero escolhido**;
   salvar e conferir `playerskins` (`mariadb qbox -e "SELECT citizenid,model,active FROM playerskins;"`).
3. Personagem existente: logar, ir a uma loja de roupa/barbearia (blips no mapa),
   cortar o cabelo, salvar, **relogar** e confirmar que a aparência voltou.
4. No multichar, o preview deve mostrar o personagem salvo (não um ped aleatório).

## 10. Riscos e limites

- Resource de terceiro = código não confiável: roda com os poderes do servidor.
  Versão fixa + SHA-256 + sem exposição na WAN (continua LAN/tailnet).
- `Config.EnablePedMenu = true` libera `/pedmenu` para `group.admin` — é o mesmo
  grupo do txAdmin, então é uma ferramenta de admin, não de jogador.
- Aparência é **dado do jogador** (skin em `playerskins`): entra no backup do
  banco (`fivem db backup`), que já cobre a tabela.
- `playerskins` guarda `skin` em `longtext` (JSON grande). 32 slots não é
  problema; com centenas de personagens, vale revisar `max_allowed_packet`.

## 11. Próximo passo (F4c)

`qbx_idcard` + `qbx_licenses` para devolver `id_card`/`driver_license` como
itens do `ox_inventory` — o metadata (`licences`, `fingerprint`, `walletid`,
`bloodtype`) já existe no `qbx_core`; falta a UI e o item.
