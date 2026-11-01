# F4c — Documentos: identidade, CNH e prefeitura

**Status:** ✅ **aceita no teste do jogador em 01/11/2026**.
Na época do registro original: boot limpo e selftest **26/26** (31/10/2026 20:09).
Hoje o selftest é **47/47** (as fases seguintes somaram checks).

## 1. O que a fase entrega

| Antes | Depois (F4c) |
|---|---|
| `metadata.licences.id = true` sem item nenhum | item `id_card` no inventário, com foto e dados |
| CNH só como metadata invisível | item `driver_license` emitido na prefeitura |
| nada de prefeitura | blip + menu da Prefeitura (documentos + emprego) |
| `starterItems` só com celular | personagem novo nasce com celular + ID + CNH |

## 2. Proveniência (tudo com SHA-256 conferido antes de extrair)

| Resource | Origem | Commit | Pacote | SHA-256 |
|---|---|---|---|---|
| `MugShotBase64` | `BaziForYou/MugShotBase64` | `9fac1e8783f4` | `MugShotBase64-9fac1e8.tar.gz` (2,6 MB) | `5a251b6b5756…17cd7` |
| `qbx_idcard` | `Qbox-project/qbx_idcard` | `6462f332b939` | `qbx_idcard-6462f33.tar.gz` (602 KB) | `09553395dc51…c235b` |
| `qbx_cityhall` | `Qbox-project/qbx_cityhall` | `9c1cd7aefdc6` | `qbx_cityhall-9c1cd7a.tar.gz` (21 KB) | `f9db177f023a…e193c` |

Registro em `/opt/fivem/packages/SHA256SUMS` (`sha256sum -c` OK). Instalados em
`resources/[standalone]/MugShotBase64`, `resources/[qbox]/qbx_idcard` e
`resources/[qbox]/qbx_cityhall`. Licenças: GPL-3.0 (`qbx_idcard`), MIT
(`qbx_cityhall`), MIT (`MugShotBase64`).

## 3. Dependências e ordem no `server.cfg`

```cfg
setr ox:locale "pt-br"        # locales do ox_lib (qbx_core/cityhall/inventory)

ensure ox_lib
ensure ox_target
ensure ox_inventory

ensure qbx_core
ensure qbx_vehicles

ensure MugShotBase64          # client-only: pedheadshot -> base64 via NUI
ensure qbx_idcard             # usa ox_inventory + MugShotBase64

ensure qbx_cityhall           # usa o export qbx_idcard:CreateMetaLicense

ensure illenium-appearance
```

`qbx_idcard` declara `dependencies { 'ox_lib', 'MugShotBase64' }` e, no load,
faz `exports.ox_inventory:displayMetadata(...)` — por isso vem **depois** do
`ox_inventory`. `qbx_cityhall` chama `exports.qbx_idcard:CreateMetaLicense`
dentro do callback, então só precisa estar depois do `qbx_idcard`.

## 4. Itens no `ox_inventory` (bloco local)

`data/items.lua` ganhou um bloco marcado no fim da tabela (reaplicar depois de
atualizar o `ox_inventory`):

| Item | Label | Peso | Observação |
|---|---|---|---|
| `id_card` | Carteira de Identidade | 10 g | `stack = false`, `close = true` |
| `driver_license` | Carteira Nacional de Habilitacao | 10 g | idem |
| `weaponlicense` | Porte de Arma | 10 g | só é emitido se `licences.weapon = true` |
| `lawyerpass` | Carteira da OAB | 10 g | reservado para o job de advogado |

O boot passou de **218** para **222** itens carregados. `phone` continua
existindo (F4).

## 5. `starterItems` (personagem novo)

`qbx_core/config/shared.lua`:

```lua
starterItems = {
    { name = 'phone', amount = 1 },
    { name = 'id_card', amount = 1,
      metadata = function(source) return exports.qbx_idcard:GetMetaLicense(source, 'id_card') end },
    { name = 'driver_license', amount = 1,
      metadata = function(source) return exports.qbx_idcard:GetMetaLicense(source, 'driver_license') end },
}
```

Isso **reverte** o contorno do §11.6 (que tinha tirado os documentos justamente
porque davam `assert` sem o `qbx_idcard`). Agora o resource existe e o
`GetMetaLicense` monta o metadata no servidor a partir do `charinfo`.

## 6. Patches locais (pt-BR)

| Arquivo | Mudança |
|---|---|
| `qbx_idcard/lang/global.js` | rótulos da carteira: Nome, Sobrenome, Registro (CID), Nascimento, Sexo, Nacionalidade |
| `qbx_idcard/config/shared.lua` | cabeçalho: Identidade, Habilitacao, Porte de Arma, OAB |
| `qbx_idcard/main/client.lua` | `displayMetadata` do inventário em pt-BR |
| `qbx_idcard/main/server.lua` | `sex` enviado como `Masculino`/`Feminino` |
| `qbx_cityhall/config/shared.lua` | blip `Prefeitura`, rótulos e empregos em pt-BR, **custo 0** |

**Por que custo 0:** ainda não existe banco/ATM (F4e) e um dos personagens está
com `cash = 0`; cobrar $50 travaria o teste. Quando a F4e entrar, volta para 50
(ou o valor que o servidor definir) — é uma linha no `config/shared.lua`.

## 7. Separação cliente x servidor (auditoria da regra)

| Ponto | Como está |
|---|---|
| Metadata do documento | **servidor**: `GetMetaLicense`/`CreateMetaLicense` leem `charinfo` do player |
| Foto (mugshot) | cliente gera o base64; o **servidor valida** prefixo `data:image/...;base64,` e limite de **512 KB** antes de gravar |
| Mostrar carteira | evento `um-idcard:server:sendData` é `AddEventHandler` (não é net event): só o handler de item do servidor dispara |
| Mostrar para outro jogador | servidor escolhe o alvo mais próximo, exige mesmo routing bucket e **≤ 3 m** |
| Prefeitura | callback valida: tipo na whitelist, `licences[id] == true`, distância **< 20 m** do city hall e `RemoveMoney` no servidor |
| Emprego | callback valida job na whitelist e distância; `SetJob` no servidor |
| `MugShotBase64` | client-only (NUI), sem evento de rede e sem dinheiro |

Nenhum `AddItem`/`AddMoney` no cliente. Ponto de atenção cosmético: o
`MugShotBase64` expõe dois comandos de debug (`base64mugshotNormal`,
`base64mugshotTrasParent`) que só imprimem no console do cliente — inofensivos,
mas podem ser removidos se incomodarem.

## 8. Gate automático (portões 2 e 3)

```text
[SELFTEST] resumo: 26/26 ok, 0 falha(s)
BOOT: 0 SCRIPT ERROR / 0 Access denied
Inventory has loaded 222 items
```

`scripts/fase-check.sh f4c` → veredito "pronto para o teste do jogador".
O selftest cobre: 10 resources, 4 exports, 5 itens, conexão do banco e 6 tabelas.

## 9. Teste do jogador (portão 4)

1. `connect 192.168.1.1:30120`, logar com personagem existente.
2. `TAB`: personagem antigo **não** tem os documentos ainda (o `starterItems`
   só roda na criação) → ir à **Prefeitura** (blip em `-265.0, -963.6, 31.2`).
3. Na prefeitura: pegar **Identidade** e **Habilitacao** (grátis nesta fase).
4. Usar o item no inventário → carteira abre com foto + dados.
5. Cortar o cabelo (barbearia) → usar de novo → **foto atualiza**.
6. Chamar outro jogador para perto (< 3 m) e usar o item → ele vê a carteira.
7. Relogar → documentos continuam no inventário.
8. Criar personagem **novo** → nasce com celular + ID + CNH (sem erro no chat).

Se algo falhar, o log útil é:

```bash
journalctl -u fivem -f | grep -iE "idcard|cityhall|mugshot|SCRIPT ERROR"
mariadb qbox -e "SELECT citizenid, inventory FROM players\G"
```

## 9.1 Erro no teste do jogador: nao conseguia fechar a carteira

**Sintoma (31/10 20:15):** usar o item abre a carteira, mas nao havia como
tirar da tela.

**Causa:** o fechamento dependia so do `keydown` do CEF, e o resource abre o NUI
com `SetNuiFocusKeepInput(true)` (para o jogador poder andar com o documento na
mao). Com o input mantido no jogo, o teclado pode nao chegar na pagina, entao o
`Backspace` do `config.js` nunca disparava — e nao existia botao nem comando de
saida.

**Correcao (patch `patches/qbx_idcard-f4c.patch`):**

| Camada | O que foi feito |
|---|---|
| cliente | `closeCard()` + thread que escuta `BACK` (177) e `ESC` (202) com o controle preso no jogo |
| cliente | comando `/fecharcarteira` como ultimo recurso |
| NUI | botao **X** no canto, `Escape`/`Backspace` tambem fecham, dica "Backspace ou X para fechar" |
| seguranca | `QBCore:Client:OnPlayerUnload` e `onResourceStop` devolvem o foco (`SetNuiFocus(false)`) |

Licao para as proximas UIs: **toda NUI precisa de saida por tecla, por botao e
por comando** — nunca depender de um unico caminho.

## 10. Limites conhecidos

- A foto é gerada **no primeiro uso** do documento; depois fica gravada no
  metadata. Se o jogador mudar o cabelo, a carteira antiga **não** se atualiza
  sozinha — é preciso um "atualizar foto" (a prefeitura pode reemitir o item).
  A carteira *exibida* mostra a foto gravada, não o ped ao vivo.
- Cada foto é base64 de até 512 KB dentro do `players.inventory` (longtext):
  com muitos personagens, revisar `max_allowed_packet` (mesma observação da F4b).
- `weaponlicense` só sai se a polícia liberar `licences.weapon` (F4d).
- `qbx_idcard` roda `lib.versionCheck` no boot: sem internet o log mostra aviso
  de versão (não impede nada).

## 11. Correção da F4c.1 (01/11/2026)

A regra "RG nasce, CNH só na prefeitura" estava **regredida** por dois pontos:

1. o patch do F4f devolveu `driver_license` ao `starterItems`, e
2. o `qbx_core` nascia com `metadata.licences.driver = true`.

Resultado: todo personagem novo nascia habilitado, e ainda ficavam **duas
verdades** (`licences.driver` e `metadata.cnh`) que podiam divergir.

O que mudou:

| Onde | Mudança |
|---|---|
| `patches/qbx_core-f4f-starteritems.patch` | `starterItems` = celular + `id_card` + `passport` (sem CNH) |
| `patches/qbx_core-f4c1-nasce-sem-cnh.patch` | `licences.driver = false` por padrão |
| `patches/qbx_cityhall-f4c1-cnh.patch` | prefeitura **não exige** licença prévia para emitir a CNH (antes era impossível tirar a primeira) |
| `srv1_documentos` | `SyncDriverLicence`: `EnsureCNH` liga `licences.driver`; novo export `RevokeCNH` desliga e marca `cnh.suspended` |
| `scripts/migrations/003-cnh-licenca-sincronia.sql` | corrige os personagens existentes: `driver = (metadata.cnh existe)` |

Efeito colateral esperado: quem nasceu habilitado por causa do bug **perde** a
licença na migration e precisa passar na prefeitura.

## 12. Próximo passo (F4d)

`qbx_police` + `qbx_evidence`: dar à ficha criminal (`metadata.criminalrecord`)
quem escreve nela — multas, mandados, apreensão, `grantlicense`. Em andamento;
ver [`f4d-police.md`](f4d-police.md) §8.
