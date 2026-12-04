# FiveM no Linux — do zero ao servidor em produção

**by XxKingxX**

[![CI](https://github.com/gsklukao/fivem-linux/actions/workflows/ci.yml/badge.svg)](https://github.com/gsklukao/fivem-linux/actions/workflows/ci.yml)

> **Comece por aqui:** [`docs/COMO-COMECAR.md`](docs/COMO-COMECAR.md) — mapa,
> pré-requisitos e o caminho mínimo em 5 passos.
> O que ainda **não** foi testado em jogo: [`docs/VALIDACAO.md`](docs/VALIDACAO.md).

Tutorial completo (instalação, configuração, hardening, operação e desenvolvimento) para montar um servidor FiveM no Linux — escrito a partir de um host real, com erros e correções registrados.

> **Status:** **F4 inteira concluída em bancada (08/11/2026) — F0…F2b, F4, F4b…F4r; só falta o teste do jogador nas fases marcadas** — servidor de RP no ar com 32 slots, **somente LAN**, systemd + **txAdmin v8.1.2** no painel `40120` (LAN/tailnet), artefato **38055**, **MariaDB 11.8.6** local, **Qbox 1.24.1** (`ox_lib`, `oxmysql`, `ox_inventory`, `ox_target`), **`illenium-appearance` 5.7.0**, **`qbx_idcard`/`qbx_cityhall`/`MugShotBase64`** (identidade/CNH), **`qbx_police`/`qbx_prison`/`ox_doorlock`** (polícia/cadeia), **`Renewed-Banking`** (banco), **`qbx_garages`/`qbx_vehicleshop`/`qbx_vehiclekeys`** (veículos), **`qbx_spawn`/`qbx_properties`** (spawn/casas), **`srv1_hud`/`qbx_radialmenu`** (HUD/radial), **`qbx_medical`/`qbx_ambulancejob`** (saúde/morte/respawn + interior do Pillbox), **`mri_Qadmin`** (painel admin), **`npwd`/`screenshot-basic`/`pma-voice`** (celular/voz), **`srv1_drops`** (bolsa de drop como prop + alvo **E**), **`srv1_noradio`** (rádio de música do carro desligado). Interações só até **3 m** (`ox_target:maxDistance`). **46 resources**, boot limpo, selftest **79/79**, banco conectado. **F3 (WAN)** só com aprovação. Nada exposto na WAN.
>
> **Requisitos de referência:** Ubuntu LTS x86-64, 2 vCPU, 4 GiB de RAM e 40 GB de disco
> como ponto de partida (o tutorial foi executado num host modesto, com folga).
> Dimensione para cima conforme slots e resources — nenhum passo depende de hardware específico.
>
> **Stack alvo:** FXServer 38055 + txAdmin + Qbox + MariaDB 11.8 + `ox_lib`/`oxmysql`/`ox_inventory`/`ox_target`, 32 slots.

---

## Estrutura

```text
.
├── docs/
│   ├── _lab/                 # medições, baselines e evidências
│   │   ├── f0-baseline.md
│   │   ├── f1-install.md
│   │   ├── f2-txadmin.md
│   │   ├── f2b-artifact-38055.md
│   │   ├── f4-qbox-mariadb.md
│   │   ├── f4b-aparencia.md
│   │   ├── f4c-documentos.md
│   │   ├── f4d-police.md
│   │   ├── f4f-garagens.md
│   │   ├── regra-cliente-servidor.md
│   │   ├── pipeline-fases.md
│   │   ├── pontos-interacao-3d.md
│   │   └── a1-rag-e-ollama.md
│   ├── _fontes/              # material bruto de pesquisa
│   │   └── informacoes.md
│   ├── COMO-COMECAR.md       # porta de entrada: mapa e caminho mínimo
│   ├── 01-instalacao.md      # F1 consolidada, em ordem de execução
│   ├── 03-wan-f3.md          # F3: liberar WAN (DDNS, portas, CGNAT, DMZ)
│   ├── VALIDACAO.md          # o que só quem está no jogo pode testar
│   ├── GUIA-RECURSOS.md      # resources no ar e como testar cada um
│   ├── SEGREDOS.md           # política de senha/key/convar
│   ├── INDICE.md             # índice da memória do projeto
│   ├── DECISOES/             # ADRs (uma por decisão)
│   ├── BUGS/                 # um arquivo por bug real
│   └── AUDITORIA/            # auditoria estática da base
├── kb/                       # RAG local (FTS5 + embeddings Ollama)
│   ├── src/                  # ingest, search, cli, mcp
│   ├── data/fivemkb.sqlite   # base (fora do Git)
│   └── sources/              # cache de natives/docs
├── tools/
│   └── localai.mjs           # trabalho de volume no Ollama (/usr/local/bin/localai)
├── templates/                # cópias versionadas do que roda no host
│   ├── server.cfg            # cfg da F4 (convars, ensure, ACEs)
│   ├── mariadb-99-fivem.cnf  # tuning do MariaDB
│   ├── fivem                 # CLI de operação (/usr/local/bin/fivem)
│   ├── fivem.service
│   ├── fivem-preflight
│   ├── resources-local/      # esqueleto para resource próprio (srv1_*)
│   └── nftables.conf
├── scripts/                  # baseline, testes de entrada, CLI
│   ├── f0-baseline.sh
│   ├── f0-inbound-test.sh
│   ├── fivem
│   ├── fivem-console
│   ├── fivem-send
│   ├── fase-check.sh         # checagem do portão (boot + selftest)
│   ├── install-local.sh      # copia resources/local/* para o server-data
│   ├── gen-pontos.lua        # gera os pontos de interação do srv1_jobblips
│   └── migrations/           # SQL aplicado à mão (playerskins)
└── README.md
```

## Fases

| Fase | Entrega | Status |
|---|---|---|
| F0 | Baseline do host + teste de link/entrada | **concluído (TCP)** |
| F1 | Pacotes, usuário, layout, artefato, firewall, systemd, boot LAN | **concluída** |
| F2 | txAdmin (painel LAN/tailnet) + testes | **concluída** |
| F2b | Atualização do artefato 35245 → 38055 (txAdmin 8.1.1 → 8.1.2) | **concluída** |
| F3 | Publicação WAN (regras `30120` em `wan0`) + metadados no portal | pendente (exige aprovação) |
| F4 | MariaDB + Qbox + recursos base (`ox_lib`, `oxmysql`, `ox_inventory`, `ox_target`) | **concluída** (falta join de validação) |
| F4b | `illenium-appearance` (aparência/roupas, gênero, `playerskins`) | **concluída** |
| F4c | `qbx_idcard` + `qbx_cityhall` + `MugShotBase64` (identidade/CNH) | **concluída** (aceita no teste 01/11/2026) |
| F4d | `qbx_police` + `qbx_prison` + `ox_doorlock` (ficha, multas, mandados, cadeia) | **concluída** (multas/licença/prisão/portão; evidência básica dentro do `qbx_police`) |
| F4e | banco/ATM (`Renewed-Banking`) | **concluída** (tabelas + conta `police` p/ repasse de multa) |
| F4f | `qbx_garages` 1.1.4 + `qbx_vehicleshop` + `qbx_vehiclekeys` (garagem, loja, chave, placa) | **garagem, loja e chaves instaladas** (falta teste do jogador e CRLV) |
| F4g | `qbx_properties` + `qbx_spawn` (casas e seletor de spawn) | **concluída em bancada** (falta testar comprar/entrar/decorar casa) |
| F4h | `srv1_hud` + `qbx_radialmenu` | **concluída em bancada** (falta teste visual no jogo) |
| F4i | `qbx_medical` (saúde/morte/laststand) | **concluída em bancada** (falta testar morte/última chance) |
| F4j | `npwd` 3.16.0 + `screenshot-basic` + `pma-voice` (celular/voz) | **concluída em bancada** (ponte QBX e schema ok; foto/voz precisam de token externo) |
| F4j2 | Correção do upload de foto (`screenshot-basic` vazio travava a câmera 15 s) + dono dos diretórios | **aplicada** (patch `f4j2`, selftest ok) |
| F4j3 | Celular enxuto: **Browser removido**, **Instagram local** (`srv1_instagram`), ícones de marca e escala 70% | **concluída em bancada** (patches `f4j1`/`f4j3`/`f4j5`; falta testar em jogo) |
| F4j4 | **WhatsApp local** (`srv1_whatsapp`): conversas, texto/foto, leitura e **chamada de voz** pelo `pma-voice` | **concluída em bancada** (patch `f4j4`, selftest 79/79; falta teste com 2 personagens) |
| F4k | Alcance único de **3 m** para toda interação (`ox_target`, convar `ox_target:maxDistance`) | **aplicado** (patch `f4k`, restart ok — falta teste visual do jogador) |
| F4l | Painel de admin `mri_Qadmin` 1.42.1 (jogadores, veículos, itens, grupos/ACE, logs) | **instalado em bancada** (tabelas criadas; grupos de staff por nível (`Dono_Z5`/`Admin_Z4`/`Coordenacao_Z3`/`Moderador_Z2`/`Suporte_Z1`); ACEs do `ox_lib`/painel aplicados no boot 08/11 (0 `Access denied`); falta abrir `/adm` no jogo e testar cada nível) |
| F4m | `qbx_ambulancejob` 1.0.0 + interior do Pillbox (`srv1_hospital_ipl`) + `/god` no painel | **instalado em bancada** (revive/respawn e `/god`; falta testar morte → desmaiado → respawn) |
| F4n | Morte em dois estágios: parada de **360 s** (desistir com E), revive de médico **ferido**, transição "IML transportando" e respawn no **cemitério** com os itens numa **bolsa** (5 min) | **aplicado** (patches `f4n`; falta teste em jogo) |
| F4o | Tela de morte NUI (`srv1_deathscreen`): trava controles, telefone, voz e interação; **E** = desistir (parada) / adiantar o IML | **aplicado** (patch `f4o`; falta teste em jogo) |
| F4p | HUD compacto no canto inferior direito (ponteiro + cinto), dinheiro nativo oculto, tela de morte em tela cheia com ECG e animação do IML (`srv1_seatbelt`) | **no ar** (restart 07/11/2026, selftest 79/79; falta teste visual do jogador) |
| F4q | **Interação única** celular × inventário × HUD (patches `ox_inventory`/`npwd`) + **rádio de música do carro desligado** (`srv1_noradio`) | **no ar** (restart 08/11/2026, selftest 79/79, 0 `Access denied`; falta teste em jogo — ver `docs/_lab/f4q-ui-exclusiva-e-radio.md`) |
| F4r | **Arremesso pelo para-brisa** sem cinto (ped atravessa o vidro e voa) + **sons por família** (cinto, mochila, baú, porta-malas, porta-luvas, clique), áudios CC0 | **no ar** (restart 08/11/2026, selftest 79/79; falta teste em jogo — ver `docs/_lab/f4r-arremesso-e-sons.md`) |
| F5 | Hardening, backup, monitoramento, auditoria | pendente |
| F6 | Documentação e publicação | pendente |
| A1 | RAG local (`fivemkb`) + Ollama (`localai`) para desenvolvimento | **concluído** (corpus fase 1) |

## Recursos pendentes (nada disso está instalado)

Levantado em 01/11/2026 varrendo `GetResourceState()` dos resources
instalados. Os nomes de *bridge* (`qb-inventory`, `qb-target`, `qb-core`,
`es_extended`, `ox_core`, `xt-prison`) aparecem no código como fallback de
compatibilidade — **não** são lacuna. `hardcap` é parado de propósito pelo
`qbx_core`.

| Resource | Para quê | Fase | Repo | Versão | Sem ele |
|---|---|---|---|---|---|
| `qbx_apartments` | apartamentos | opcional | `Qbox-project/qbx_apartments` | **arquivado** ("Unmaintained") | personagem nasce no seletor do `qbx_spawn` |

`qbx_prison` saiu da lista em 01/11: instalado em `[qbox]/qbx_prison`
(upstream **arquivado**, "Not Maintained"), com patch local
`patches/qbx_prison-f4d.patch` e itens `electronickit`/`gatecrack` em
`patches/ox_inventory-f4d-prison-itens.patch`.

`qbx_spawn`, `qbx_properties` e `qbx_radialmenu` saíram em 01/11
(F4g/F4h). O `qbx_hud` foi **substituído pelo `srv1_hud` em 07/11** (HUD
própria, sem CDN; o `qbx_hud` fica na pasta, desativado). Aviso: o **release
`v0.1.0` do `qbx_radialmenu` não funciona** com
o `qbx_core` 1.24.1 (`@qbx_core/modules/utils.lua:10: nil` — o manifest antigo
carrega `shared/locale.lua` e o módulo deprecado exige `modules/lib.lua`).
Instalado o `main` (pós-refactor para `ox_lib` locale).

`qbx_medical` e `npwd` saíram em 01/11 (F4i/F4j). O `npwd` trouxe junto
`screenshot-basic` 1.0.1 e `pma-voice` 7.0.1 — sem eles o fxmanifest do celular
não deixa o resource iniciar.

Em 07/11 (F4j2–F4j4) o celular passou a ser **do servidor**: o app **Browser**
saiu (abria qualquer site), entraram o **Instagram** (`srv1_instagram`) e o
**WhatsApp** (`srv1_whatsapp`, com chamada de voz pelo canal do `pma-voice`).
As duas telas vivem dentro do `npwd` e conversam com resources server-only; a
única saída de rede é o upload de foto no Fivemanage (`SCREENSHOT_BASIC_TOKEN`
em `secrets.cfg`). Ver `docs/_lab/f4j3-auditoria-celular.md` e
`docs/_lab/f4j4-whatsapp.md`.

## Baseline em números (F0)

| Métrica | Valor |
|---|---|
| Upload | ~100 Mbps (exemplo medido) |
| Download | ~500 Mbps (exemplo medido) |
| Latência (1.1.1.1) | ~15 ms, 0% perda (exemplo) |
| RAM | 4 GiB+ (o host de teste tinha folga) |
| Disco | 40 GB+ (artefato + `server-data` ocupam poucos GB) |
| Conntrack | uso baixíssimo com 1 servidor (`nf_conntrack_count`) |
| Entrada WAN TCP 30120 | 4/4 nós externos OK |
| Porta após o teste | fechada novamente (auto-rollback) |

Detalhes e erros/correções: [`docs/_lab/f0-baseline.md`](docs/_lab/f0-baseline.md).

## Estado do servidor (F1 + F2 + F2b + F4)

| Item | Valor |
|---|---|
| Artefato | FXServer **38055** (`current` → `artifacts/38055`), SHA-256 local no `MANIFEST`; **35245** mantido para rollback |
| Dados | `cfx-server-data` @ `c6afa39` (20 resources, com `chat` copiado) |
| Usuário | `fivem` (sem shell) / grupo `fivemadm` |
| Serviço | `fivem.service` (systemd, sandbox, cgroup com limite de CPU/RAM, `KillMode=mixed`) |
| Logs | `journalctl -u fivem` + `server-data/txData/default/logs/` |
| Jogo | `30120` TCP+UDP — **somente LAN** |
| txAdmin | **v8.1.2** embutido — `40120/tcp`, **somente LAN/tailnet** |
| Painel | `http://192.168.1.10:40120` (LAN) · `http://<IP-da-tailnet>:40120` (VPN) |
| Admin | conta `admin` (login Cfx.re), `txData/admins.json` |
| txData | `/opt/fivem/server-data/txData` (via `TXHOST_DATA_PATH`) |
| WAN | **nenhuma porta aberta** |
| Boot | painel sobe o jogo: valida key, 13 resources, `30120` TCP+UDP ativos |
| Slots | `sv_maxclients 32` / OneSync `true` |
| Game build | `3889` (default do txAdmin 8.1.2; ajustável no painel) |
| `sv_lan` | `false` (necessário para identifiers/txAdmin; WAN segue barrada no firewall) |
| Resiliência | `restart` e `kill -9` testados (systemd reergue) |

### Banco e framework (F4)

| Item | Valor |
|---|---|
| Motor | **MariaDB 11.8.6** (`1:11.8.6-5ubuntu0.1`, pacote do Ubuntu; mínimo do Qbox é 10.9) |
| Escuta | `127.0.0.1:3306` — **nunca** na LAN/WAN; não existe regra de firewall para `3306` |
| Tuning | `/etc/mysql/mariadb.conf.d/99-fivem.cnf` (buffer pool 512M, `max_connections` 64, `utf8mb4`) |
| Banco | `qbox` (`utf8mb4_unicode_ci`) + usuário dedicado `qbox@127.0.0.1` |
| Credencial | `mysql_connection_string` no `secrets.cfg` (`600`), nunca no Git |
| Tabelas | 6 — `players`, `bans`, `player_groups`, `player_vehicles`, `users`, `ox_inventory` |
| Framework | **Qbox** — `qbx_core` **1.24.1** + `qbx_vehicles` **1.4.2** |
| Bibliotecas | `ox_lib` **3.41.0**, `oxmysql` **2.14.3**, `ox_inventory` **2.48.1**, `ox_target` **1.18.1**, `cfxlua-require` |
| Inventário | 50 slots / 30 kg por jogador (`inventory:slots` / `inventory:weight`) |
| Spawn | `-540.58, -212.02, 37.65` (208.88) — `startingApartment = false` |
| Starter | celular + `id_card` + `passport` (F4c.1: **sem** `driver_license` — CNH só na prefeitura) |
| Documentos | `qbx_idcard` (item com foto base64) + `qbx_cityhall` (prefeitura) |
| Gate | `srv1_selftest` no boot + `scripts/fase-check.sh` |
| Layout | `resources/[ox]` (bibliotecas), `resources/[qbox]` (framework) e `resources/[illenium]` (aparência) |
| Aparência | **illenium-appearance 5.7.0** — `playerskins`, criador no 1º personagem, lojas/barbearia (locale `pt-BR`) |
| Proveniência | zips em `/opt/fivem/packages` + `SHA256SUMS` conferido antes de extrair |
| Backup do banco | `fivem db backup` → `/opt/fivem/backups/db/*.sql.gz` (`600`, mantém 14) |
| Backup automático | `fivem-backup.timer` (diário, 04:30) → `txData` + dump do banco, 7 diários + 4 semanais em `/opt/fivem/backups` |
| ACEs | `group.admin`: `admin allow` + `command allow` + `add_principal` do dono no cfg (o txAdmin v8 não cria principal em runtime) + `deny` em `quit`/`add_ace`/`add_principal`/`remove_*` |

> **Boot limpo:** 0 `Warning`, 0 `SCRIPT ERROR`, 0 `Access denied`, e
> `Database server connection established!`. Restam só duas linhas cosméticas de
> `No such command a.` / `ver.` (§11.9) e o `Argument count mismatch` do txAdmin
> (§11.10).

> No modo txAdmin, `fivem send`/`fivem say` são bloqueados de propósito: o FIFO
> de stdin fala com o **monitor**, não com o servidor de jogo. Comandos de jogo
> vão pelo console do painel.

## Operação rápida

```bash
fivem                 # status (estado, uptime, online, WAN)
fivem start           # inicia (painel + jogo)
fivem stop            # para (confirma)
fivem restart -y      # reinicia e espera voltar
fivem boot            # log completo do boot atual
fivem log -f          # log ao vivo
fivem players         # quem está online
fivem db              # banco: versão, tamanho, tabelas, jogadores, último backup
fivem db backup       # dump comprimido + teste do .gz + retenção de 14
fivem edit            # edita o server.cfg
```

```text
$ fivem db
Banco (MariaDB local)
  versao : 11.8.6-MariaDB-5ubuntu0.1 from Ubuntu
  banco  : qbox (0.31 MB)
  tabelas: 6
  jogadores: 0
  conexoes: 11 (64 max)
  backup : /opt/fivem/backups/db/qbox-20261031-165032.sql.gz
```

```text
$ fivem db backup
backup: /opt/fivem/backups/db/qbox-20261031-165032.sql.gz (4.0K)
retencao: 1 arquivos em /opt/fivem/backups/db
```

Consulta direta (somente leitura, como administrador — `sudo`):

```bash
mariadb qbox -e "SELECT citizenid, name, job, JSON_EXTRACT(money,'\$.cash') AS cash FROM players;"
```

Painel: `http://192.168.1.10:40120` — console, players, config e logs do jogo.

No cliente (mesma LAN): **F8** → `connect 192.168.1.10:30120`.

## Ferramentas de desenvolvimento

Não são necessárias para jogar — existem para construir e depurar (A1).

```bash
fivemkb status                  # acervo: chunks, vetores, versões
fivemkb search "sv_lan identifiers" --limit 3
fivemkb ask "ped invisível no spawn" --as-of 2026-10-31
fivemkb ingest resources        # depois de mexer em resource
fivemkb embed                   # gera vetores que faltam (natives ficam fora)

localai check                   # modelo local, VRAM, orçamento
localai expand "erro de spawn"  # termos para a busca
localai triage --journal --since "17:22"
localai sum /tmp/dump.txt --max-chunks 3
```

O acervo tem escopo (`fivem`/`shopee`/`infra`) e metadados temporais
(`version`, `as_of`, `history`); a saída do modelo local é insumo, nunca
decisão. Detalhes em [`a1-rag-e-ollama.md`](docs/_lab/a1-rag-e-ollama.md).

## Decisões fechadas

- Host isolado (usuário dedicado, systemd sandbox, cgroup).
- Jogo: `30120` TCP+UDP **liberado na LAN**; WAN só na F3, com aprovação explícita.
- txAdmin: `40120/tcp` **somente LAN/tailnet** (nunca na WAN).
- txAdmin **embutido** no artefato (modo monitor, sem `+exec` na unit); dados em
  `server-data/txData`; `KillMode=mixed` para o stop ser orquestrado por ele.
- Artefato: seguir o **"latest"** da API da Cfx.re (com o anterior mantido para
  rollback), porque o "recommended" fica congelado e trava o txAdmin.
- Framework: **Qbox** (começando do zero).
- Banco: **MariaDB do pacote do Ubuntu (11.8.6)**, não a 12.3 LTS do site —
  atende o mínimo do Qbox (10.9), recebe correção pelo `apt` e evita mais um
  repositório externo. O caminho para a 12.3 fica documentado na F4 (§2.1).
- Instalação do framework **manual** (não pela *recipe* do txAdmin): cada
  recurso entra com versão e SHA-256 registrados em `packages/SHA256SUMS`.
- Banco **nunca** escuta fora de `127.0.0.1`; não existe regra de firewall para `3306`.
- ACEs de `group.admin` declarados no `server.cfg` (não em runtime): o `ox_lib`
  tenta `add_ace` a partir de script, o que o console recusa. Efeito colateral
  aceito: `/addpermission` no jogo é negado — permissão se edita no `cfg`.
- Slots: **32** (medir CPU antes de subir).
- License key: preenchida manualmente pelo dono no `secrets.cfg`.
- Backup: `restic` + `fivem db backup` + `txData`.

## Como reproduzir o baseline

```bash
sudo bash scripts/f0-baseline.sh
```

O script é **somente leitura**: não instala, não altera firewall e não abre portas. A saída vai para `docs/_lab/f0-baseline-<timestamp>.txt`.

## Avisos

- **Nunca** publique `sv_licenseKey`, senha do banco, webhooks ou o IP real em screenshots.
- O `info.json` do servidor expõe `sv_licenseKeyToken` — **nunca** publique esse JSON.
- O `txData` (admins.json com hashes, bans, logs) ainda **não** entra no backup: pendência da F5.

## Pendências imediatas

- **F4 fechada**: spawn visível, inventário (`TAB`) e celular confirmados
  (celular em `players.inventory` dos 2 personagens).
- **F4c fechada** (01/11/2026): ID/CNH na prefeitura, foto que acompanha o
  corte de cabelo, pedido com aceite/recusa e persistência conferidos.
- **F4c.1 corrigida**: personagem novo nasce com RG/passaporte e **sem** CNH
  (`licences.driver = false`); a CNH sai na prefeitura e liga os dois
  metadados. Migration `003-cnh-licenca-sincronia.sql` aplicada.
- **F4d fechada em bancada** (01/11/2026): política com ficha, multas,
  mandados, prisão e portão (`ox_doorlock` + `qbx_prison`). Falta teste do
  jogador e `qbx_evidence` (a evidência básica está dentro do `qbx_police`).
- **F4e**: `Renewed-Banking` v2.1.4 instalado com as tabelas e a conta
  `police` (repasse de multa). Falta abrir caixa/ATM em jogo.
- **F4g**: `qbx_spawn` + `qbx_properties` instalados, tabelas criadas; falta
  o teste do jogador (spawn, comprar casa, baú).
- **F4h**: `srv1_hud` (substituiu o `qbx_hud`) + `qbx_radialmenu` (main — o
  release v0.1.0 não roda no core 1.24.1); falta olhar a HUD e o radial
  (tecla `Z`) em jogo.
- **F4f**: garagem, loja e chaves testadas em bancada; falta o teste do
  jogador do ciclo comprar → retirar → guardar.
- **F4i**: `qbx_medical` no ar (sem SQL nem item). Falta testar dano,
  sangramento, downed e laststand em jogo.
- **F4j**: `npwd` 3.16.0 + `screenshot-basic` + `pma-voice` no ar, ponte QBX
  inicializada e schema `npwd_*` importado. Falta abrir o celular (`F1`) em
  jogo e decidir se entra token de upload (câmera/mensagem de voz).
- **F4m**: `qbx_ambulancejob` + `srv1_hospital_ipl` (interior do Pillbox) no ar;
  revive do painel passou a usar `exports.qbx_medical:Revive` e existe `/god`.
  Falta o teste em jogo: desmaiado + revive (mantém inventário) → morto +
  respawn em cama (perde inventário). Ver `docs/_lab/f4m-ambulancejob.md`.
- **F4n**: morte em dois estágios — parada de 360 s (desistir segurando E),
  revive de médico levanta **ferido** e o respawn final é no **cemitério**
  (`-1722, -228, 55`), com a transição "IML transportando" e os itens numa
  **bolsa no chão** que some em 5 min; check-in do hospital cura 100%.
  Falta o teste em jogo. Ver `docs/_lab/f4n-morte-cemiterio.md`.
- **F5p**: corrida rápida da dragclean (marker + `E`, treino/duelo/registro)
  com as coordenadas do repo `exemplo/vrp-racing`; tempo no servidor e recorde
  na classe `quick`. Falta teste com jogador. Ver
  `docs/_lab/f5p-dragclean-interacao.md`.
- Rotacionar a license key do portal Cfx.re: ela apareceu em uma saída de
  terminal durante o diagnóstico da F4. Trocar no `portal.cfx.re` e atualizar
  `secrets.cfg` (`fivem restart -y`). Não há motivo para manter a key atual.
- **Nunca** cole a license key no chat, em issue ou em commit — só no `secrets.cfg`.
- **Nunca** rode o FXServer como root.
- **Nunca** use `flush ruleset` no `nftables` deste host (apaga as tabelas do Tailscale).
- Antes de qualquer mudança de firewall: `nft -c -f /etc/nftables.conf` e backup em `backups/`.
- Recursos FiveM rodam código no servidor: trate todo script de terceiro como não confiável.

## Erros e correções (índice)

Cada fase tem a sua própria seção de erros, com a saída real e o que resolveu:

| Fase | Documento | Erros documentados |
|---|---|---|
| F2 | [`f2-txadmin.md`](docs/_lab/f2-txadmin.md) §4 | `E1005`, SIGSEGV no stop, `ProcSubset`, painel em `0.0.0.0` |
| F2b | [`f2b-artifact-38055.md`](docs/_lab/f2b-artifact-38055.md) §5 | SEGV não era do sandbox, game build, `sv_maxclients` renomeado |
| F4 | [`f4-qbox-mariadb.md`](docs/_lab/f4-qbox-mariadb.md) §11 | `inventory:framework`, `qbx_vehicles`, ordem do `ox_target`, tabelas fantasma, `qbx_idcard`, `add_ace` negado, `No such command a./ver.`, **ped invisível no spawn**, **`SCRIPT ERROR` de `playerskins`** |
| F4b | [`f4b-aparencia.md`](docs/_lab/f4b-aparencia.md) §4 | `No such export GetCoreObject in resource qb-core` (ordem do `ensure`), `version "main"` no manifest |
| F4c | [`f4c-documentos.md`](docs/_lab/f4c-documentos.md) §3 | ordem `ox_inventory` → `qbx_idcard`; `starterItems` volta a dar `assert` se o `qbx_idcard` não estiver rodando |
| A1 | [`a1-rag-e-ollama.md`](docs/_lab/a1-rag-e-ollama.md) §7 | limitações medidas do 3B local: formato ignorado, classificação errada, alucinação de nome |
| Rede | [`rede-link-2026-11-17.md`](docs/_lab/rede-link-2026-11-17.md) §2–§4 | **`30120/tcp` vazado na WAN** (linha sem `iif`), DNS 1,8 s por **35% de perda após o BRAS**, `chrony` sem sincronismo (NTS morrendo) |

## Links úteis

- Servidor vanilla: https://docs.fivem.net/docs/server-manual/setting-up-a-server-vanilla/
- txAdmin: https://docs.fivem.net/docs/server-manual/setting-up-a-server-txadmin/
- Download de artefatos: https://docs.fivem.net/docs/server-download/
- Comandos/convars: https://docs.fivem.net/docs/server-manual/server-commands/
- Segurança de eventos: https://docs.fivem.net/docs/developers/server-security/
- Portal Cfx.re (license key): https://portal.cfx.re
- `cfx-server-data`: https://github.com/citizenfx/cfx-server-data
- Qbox (instalação): https://docs.qbox.re/installation
- Qbox (recursos): https://docs.qbox.re/resources/qbx_core
- `qbx_core`: https://github.com/Qbox-project/qbx_core
- `qbx_vehicles`: https://github.com/Qbox-project/qbx_vehicles
- ox: https://overextended.dev · `ox_inventory`: https://overextended.dev/ox_inventory
- MariaDB: https://mariadb.org/documentation/
- restic: https://restic.readthedocs.io
- nftables: https://wiki.nftables.org

## Licença

- Texto: CC BY-SA 4.0
- Scripts: MIT

O `LICENSE` (MIT) cobre o código e os scripts deste repositório
(`scripts/`, `templates/`, `resources/local/`, `kb/src/`, `tools/`). Os
capítulos de documentação em `docs/` são CC BY-SA 4.0. Recursos de terceiros
(`resources/`, `packages/`, `patches/`) mantêm as licenças de origem.
