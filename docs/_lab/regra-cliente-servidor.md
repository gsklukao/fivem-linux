# Regra de arquitetura — cliente x servidor

Vale para **todo** recurso e toda funcionalidade deste servidor, inclusive os de
terceiro (nesse caso, a regra vira critério de aceitação: se o recurso não
separa, ele não entra — ou entra com patch documentado).

## 1. O princípio

> O **servidor** é a única fonte de verdade. O **cliente** só pede e desenha.

Se o dado vale dinheiro, item, identidade, permissão, posição persistida ou
registro (ficha, multa, placa, chave de casa), ele **nasce e muda no servidor**.

## 2. O que pode viver no cliente

- NUI/HTML, câmera, animação, blip, marker, som, texto 3D;
- leitura de cache para desenhar (`cache` do `ox_lib`, `PlayerData` recebido);
- captura de intenção do jogador (menu, target, comando, tecla);
- predição puramente visual (nada que volte para o banco).

## 3. O que só pode viver no servidor

| Domínio | Dono |
|---|---|
| `cash` / `bank` | `qbx_core` (server) |
| itens, metadata, peso | `ox_inventory` (server) |
| licenças, ficha criminal, impressão digital | `qbx_core` metadata (server) |
| multas, mandados, evidências | `qbx_police` (server) |
| veículos, placa, garagem | `qbx_vehicles` / `qbx_garages` (server) |
| casas, chaves, móveis | `qbx_properties` (server) |
| job/gang/permissão (ACE) | `qbx_core` + ACEs no `server.cfg` |
| posição salva, saúde, status | `qbx_core` (server) |
| sorteio, preço, dano, loot | servidor |

## 4. Contratos (o que se usa para conversar)

- **Servidor → cliente** para empurrar estado: `TriggerClientEvent`.
- **Cliente → servidor** só com **intenção**, nunca com valor final:
  `TriggerServerEvent('loja:comprar', 'agua')` — e **não**
  `TriggerServerEvent('loja:comprar', 'agua', 1, 5000)`.
- **Pergunta/resposta**: `lib.callback.register` (server) + `lib.callback.await`
  (client). O handler sempre recebe `source` como 1º argumento e **revalida**
  tudo (existe? é do jogador? está perto? tem saldo? tem permissão?).
- **Evento que só o servidor dispara**: no handler, cortar na entrada com
  `if GetInvokingResource() then return end`.
- **Nunca** aceitar `src`/`citizenid` vindos do payload: usar sempre o `source`
  do evento (é o único identificador que o cliente não consegue forjar).

## 5. Checklist obrigatório (usar em toda fase)

- [ ] quem escreve no banco? (servidor)
- [ ] o cliente manda o quê? (só id/índice/quantidade 1)
- [ ] o servidor revalida: dono, distância, estado, saldo, permissão
- [ ] falha devolve erro ao cliente (`lib.notify`) e **loga** no servidor
- [ ] `GetInvokingResource()` nos eventos server-only
- [ ] cooldown/rate limit em ação repetível (comprar, usar, sacar)
- [ ] teste negativo: disparar o evento pelo F8 com payload adulterado
- [ ] sem `print` de dado sensível (license key, senha, token)

## 6. Como auditar rápido (antes de aceitar um recurso novo)

```bash
R=/opt/fivem/server-data/resources/<pasta>/<recurso>

# 1. eventos de servidor e se usam `source`
grep -rn "RegisterNetEvent\|RegisterServerEvent" -A4 "$R/server" | grep -n "source" 

# 2. dinheiro/item saindo do cliente (deve dar 0 linhas)
grep -rn "AddMoney\|RemoveMoney\|AddItem\|RemoveItem" "$R/client"

# 3. callback que ignora o source (primeiro parâmetro `_`)
grep -rn "lib.callback.register" "$R/server" | grep "function(_"

# 4. banco escrito no cliente (deve dar 0 linhas)
grep -rn "MySQL\.\|exports.oxmysql" "$R/client"
```

Achados de auditoria viram item de patch **ou** de rejeição — com o número da
linha no `docs/_lab/f4x-*.md`.

## 7. Estado da auditoria dos recursos instalados (31/10/2026)

| Recurso | Separação | Observação |
|---|---|---|
| `qbx_core` | OK | dinheiro/item/identidade no server; cliente recebe `PlayerData` |
| `ox_inventory` | OK | item só muda via server; cliente é UI |
| `ox_target` | OK | cliente (interação), sem escrita |
| `ox_lib` | OK | biblioteca; `lib.callback` já força `source` no 1º argumento |
| `illenium-appearance` | OK com ressalva | `saveAppearance` usa `source` → `citizenid` (correto). Ressalva: `generateOutfitCode(_, outfitID)` ignora o `source` e aceita `outfitID` do cliente — dá para gerar código de outfit alheio (dado cosmético, sem dinheiro). Anotado para patch quando mexermos em outfits. |
| `MugShotBase64` | OK | client-only (NUI): converte pedheadshot em base64. Sem evento de rede, sem dinheiro, sem banco. |
| `qbx_idcard` | OK | metadata montado no servidor a partir do `charinfo`; o cliente só manda a foto, e o servidor valida prefixo base64 + limite de 512 KB. O evento que exibe a carteira é `AddEventHandler` (não é net event) e o alvo é escolhido no servidor (mesmo bucket, ≤ 3 m). |
| `qbx_cityhall` | OK | callback valida tipo na whitelist, `licences[id] == true` (exceto `driver`, que é o documento a conquistar), distância < 20 m do city hall e cobra com `RemoveMoney` no servidor; `SetJob` só com job da whitelist. |
| `qbx_garages` | OK com ressalva | retirar/guardar chamam callback com `source`; o servidor confere dono/citizenid e estado. Ressalva: `doorsLocked = true` depende do `qbx_vehiclekeys` estar de pé para o carro não sair trancado sem chave. |
| `qbx_vehiclekeys` | OK | chave entregue server-side (`SetOwner`); cliente só usa. Letreiro do veículo (placa) é `metadata` do item, não do cliente. |
| `qbx_vehicleshop` | OK com ressalva | compra valida dinheiro no servidor e cria a linha em `player_vehicles`. Ressalva: cria com `garage = NULL`/`state = OUT`; o carro só entra na garagem depois de estacionar (o resto cai no `impoundlot` com `depotPrice = 0`). |
| `qbx_police` | OK com ressalva | `IssueFine`/`BillPlayer`/`Radar` validam cargo `leo` + `onduty`, distância e faixa de valor no servidor. Ressalva histórica: dependiam de `exports['Renewed-Banking']` e estouravam depois de remover o dinheiro — corrigido em `patches/qbx_police-f4d-multas.patch`. |
| `qbx_evidence` | não instalado | evidência básica vive em `qbx_police/client/evidence.lua` (client-side). Instalar na F4d antes da WAN. |
| `srv1_documentos` | OK | CNH é metadata escrita só no servidor (`EnsureCNH`/`RevokeCNH`/`GrantCategory`); cliente só lê via export. |
| `srv1_ilegal` | OK | `forceOpenInventory` só depois de validar preço/item no servidor; preço final nunca vem do cliente. |
| `srv1_jobblips` | OK | client-only e sem dado de jogador: desenha lista de coordenadas do config e o job que o servidor já mandou. |
| `srv1_garagem` | OK | comando admin (`IsOptin` + `group.admin`), valida modelo/garagem/dono e cria pelo export `qbx_vehicles:CreatePlayerVehicle`. Desligado em produção (`Config.AdminCommands = false`). |

## 8. Por que isso importa neste servidor

- Todo recurso de terceiro roda com os poderes do servidor: um evento sem
  validação é dinheiro/item de graça.
- O servidor é **LAN-only** hoje, mas a F3 (WAN) transforma qualquer furo em
  exploração por estranhos. A regra é pré-requisito da F3.
- Ficha, multa, placa e casa são dados que o jogador *sente*: quando o cliente
  decide, aparece dinheiro do nada e ninguém consegue provar quem fez.
