# Patches locais dos resources de terceiro

Recursos de terceiro entram **sem edição** (versão + SHA-256 em
`/opt/fivem/packages/SHA256SUMS`). Quando é preciso mexer, a mudança fica aqui
como patch, para poder ser reaplicada depois de atualizar o resource.

## Como aplicar

```bash
# 1. baixar/extrair a versão registrada em packages/SHA256SUMS
# 2. aplicar dentro da pasta do resource
cd "/opt/fivem/server-data/resources/[qbox]/qbx_idcard"
patch -p1 < $HOME/FIVEM/patches/qbx_idcard-f4c.patch

# 3. dono/permissao e restart
chown -R fivem:fivemadm .
fivem restart -y
```

## Índice

| Patch | Resource / versão | O que muda |
|---|---|---|
| `qbx_idcard-f4c.patch` | `Qbox-project/qbx_idcard` @ `6462f33` | pt-BR (rótulos, sexo), **profissão/cargo** na identidade/passaporte, **passaporte**, integração com `srv1_documentos` (CNH), **sem foco de mouse** (overlay, só Backspace fecha), `/fecharcarteira`, fechamento garantido no unload/stop |
| `qbx_cityhall-f4c.patch` | `Qbox-project/qbx_cityhall` @ `9c1cd7a` | pt-BR (blip, documentos, empregos) e custo 0 dos documentos até a F4e (banco) |
| `qbx_core-f4d-locale.patch` | `Qbox-project/qbx_core` @ `1.24.1` | pt-BR: 7 chaves que faltavam no `locales/pt-br.json` (`not_optin`, `optin_set`, `command.optin.help`, `location_not_exist`, `character_delete_failed`, `fetching_user`, `creating_user`). Sem elas o ox_lib cai no `en.json` e o `/optin` fala inglês |
| `qbx_core-f4f-starteritems.patch` | `Qbox-project/qbx_core` @ `1.24.1` | `starterItems`: personagem novo nasce com celular + `id_card` + `passport` (metadata montado no servidor pelo `qbx_idcard`). **Não** dá `driver_license`: CNH só na prefeitura |
| `qbx_core-f4c1-nasce-sem-cnh.patch` | `Qbox-project/qbx_core` @ `1.24.1` | `metadata.licences.driver = false` por padrão (antes `true`, todo personagem nascia habilitado) |
| `qbx_cityhall-f4c1-cnh.patch` | `Qbox-project/qbx_cityhall` @ `9c1cd7a` | a prefeitura emite a CNH **sem exigir licença prévia** (senão era impossível tirar a primeira) e liga `licences.driver` ao entregar o documento |
| `qbx_police-f4d-multas.patch` | `Qbox-project/qbx_police` (snapshot `main`) | `IssueFine`/`BillPlayer`/`Radar` deixam de exigir `Renewed-Banking`: `depositToPoliceAccount()` só deposita se o banco estiver rodando, sem estornar a multa nem estourar depois de remover o dinheiro. Também valida índice do radar e faixa de valor |
| `qbx_police-f4d-licenca.patch` | `Qbox-project/qbx_police` (snapshot `main`) | `/grantlicense driver` cria a CNH (`EnsureCNH`) e `/revokelicense driver` suspende (`RevokeCNH`) — antes revogar deixava o documento válido na mão do jogador |
| `qbx_police-f4d-locale.patch` | `Qbox-project/qbx_police` (snapshot `main`) | `locales/pt-br.json` completo: 0 chaves faltando em relação ao `en.json` (multas, comandos, progressbar, e-mail) |
| `qbx_vehicles-f4f-placa.patch` | `Qbox-project/qbx_vehicles` @ `1.4.2` | placa gerada pelo padrão da convar `sv_platePattern` (default do upstream se a convar não existir) |
| `ox_inventory-f4c-itens.patch` | `overextended/ox_inventory` | bloco local de documentos: `id_card`, `passport`, `driver_license`, `weaponlicense`, `lawyerpass` |
| `qbx_police-f4f-helicam.patch` | `Qbox-project/qbx_police` | fecha a NUI do helicam (`heliclose` + `disablescan`) quando o veiculo some com o menu aberto — era o "retangulo branco" que ficava na tela ao guardar o helicoptero |
| `qbx_police-f4f-servico.patch` | `Qbox-project/qbx_police` | `/setjob` deixa o jogador **em servico por default** (`defaultDuty = true`), entao dava para puxar viatura/helicoptero sem bater ponto. Agora o callback `qbx_policejob:server:spawnVehicle` valida no **servidor**: so job `leo` **e** `onduty` |
| `ox_inventory-f4f-servico.patch` | `overextended/ox_inventory` | (1) conserta `createBlip(blip, target.coords)` que estourava quando o shop usa `targets` (formato `loc`) — era o **arsenal da policia sem menu**; (2) shop com `groups` passa a exigir **estar em servico** (arsenal, medicina, mecanica), com aviso no cliente |
| `ox_inventory-f4g-shops.patch` | `overextended/ox_inventory` | (1) `Medicine` ganha a caixa do balcao em `targets` — estava `targets = { }`, e com `inventory:target "true"` o shop ficava **sem zona nenhuma** (balcao do hospital morto); (2) `BlackMarketArms` perde o `targets = { }` vazio **de proposito**: sem zona, o Mercado Negro so abre pelo `/ilegal` (`srv1_ilegal` → `forceOpenInventory`) |
| `qbx_prison-f4d.patch` | `Qbox-project/qbx_prison` @ `977634b` (main, repo **arquivado**) | (1) `ox_doorlock` opcional: sem o guard, concluir o hack do portao estourava (`exports.ox_doorlock` ausente) e a fuga ficava travada; (2) `RegisterShop('Canteen')` sai do escopo do arquivo e vira retry em `CreateThread` — o `ox_inventory` registra o export do modulo de lojas **depois** de "Started resource", então o `ensure qbx_prison` morria com `No such export RegisterShop`; (3) `locales/pt-br.json` novo (o upstream só tem `pt.json`, e o servidor roda `ox:locale "pt-br"`) |
| `ox_inventory-f4d-prison-itens.patch` | `overextended/ox_inventory` (aplicar **depois** do `-f4c-itens`) | itens `electronickit` e `gatecrack`, exigidos pelo prisonbreak do `qbx_prison`: sem eles `Items().gatecrack.name` estoura (nil) ao chegar no portao |
| `Renewed-Banking-f4e-locale.patch` | `Renewed-Scripts/Renewed-Banking` @ `v2.1.4` | `locales/pt-br.json` novo (o upstream só tem `pt.json`, pt-PT, e o servidor roda `ox:locale "pt-br"`): 92 chaves traduzidas, mesmas do `en.json` |
| `qbx_spawn-f4g-locale.patch` | `Qbox-project/qbx_spawn` @ `v0.1.1` | `locales/pt-br.json` novo (o upstream só tem `pt.json`, pt-PT) |
| `qbx_radialmenu-f4h-locale.patch` | `Qbox-project/qbx_radialmenu` @ `main` (pós-`v0.1.0`) | `locales/pt-br.json` novo. Além das chaves do `en.json`, inclui `error.not_in_vehicle` (usada no `client/main.lua` mas **ausente** do `en.json`) |
| `qbx_prison-f4d1-skillcheck.patch` | `Qbox-project/qbx_prison` @ `977634b` (aplicar **depois** do `-f4d`) | troca o minigame `mhacking` (sem upstream mantido, só reupload) por `lib.skillCheck` do `ox_lib` no hack do portão; mesmo contrato `onHackDone(sucesso)` |
| `npwd-f4j-config.patch` | `project-error/npwd` @ `3.16.0` | `config.json`: `defaultLanguage` → `ptbr` (o bundle traz `locale/ptbr.json`) e `debug.sentryEnabled` → `false` (servidor LAN-only, sem telemetria saindo) |

## Regra

- Patch só entra se passar pelo checklist de `regra-cliente-servidor.md`.
- Patch tem que ser pequeno e legível: se virar reescrita, o certo é fork
  próprio versionado, não patch.
