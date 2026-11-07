# F4i — Saúde, morte e última chance (`qbx_medical`)

Status: **concluída em bancada em 01/11/2026**. Falta testar em jogo: levar
dano, sangrar, cair (downed), laststand e morrer/ser revivido.

## Por que

Sem ele o `qbx_core` faz `enableHealthInitialization` sozinho: restaura vida
no spawn e não existe sangramento, membro ferido, downed nem laststand. O
`qbx_medical` assume essas quatro coisas (dano por parte do corpo, sangramento,
queda e última chance) e expõe os exports que os jobs de saúde vão usar.

## Ficha

| Item | Valor |
|---|---|
| Origem | `Qbox-project/qbx_medical` **1.0.0** (`main`, sem release) |
| Pacote | `/opt/fivem/packages/qbx_medical-main.zip` (SHA em `SHA256SUMS`) |
| Pasta | `[qbox]/qbx_medical` |
| Depende | `ox_lib`, `qbx_core` — `ensure` **depois** do `qbx_core` |
| SQL/itens | **nenhum** — não cria tabela nem item |
| Locale | já vem com `locales/pt-br.json` (39 chaves, igual ao `en.json`) |

## Integração com o core

`qbx_core/server/events.lua:200` decide sozinho:

```lua
if characterConfig.enableHealthInitialization ~= false
   and GetResourceState('qbx_medical') ~= 'started' then
```

Ou seja: **não** é preciso mexer em `enableHealthInitialization` (segue
`true`). Com o `qbx_medical` started o core não restaura vida; se o resource
sair do ar, o core volta a restaurar — que é o comportamento seguro.

## Exports

| Export | Para quê |
|---|---|
| `Revive(src)` | levanta o jogador (usado por hospital/ambulância) |
| `Heal(src)` | cura cheio |
| `HealPartially(src, amount?)` | cura parcial/parte do corpo |
| `GetPlayerStatus(src)` | ferimentos legíveis, nível de sangramento, armas que causaram dano |
| `ResetHungerAndThirst(src)` | zera fome/sede (hospital) |

Também escuta `txAdmin:events:healedPlayer` (o "reviver" do painel funciona).

## O que ainda depende dele (não instalado)

`qbx_ambulancejob` / `qbx_hospital` usam esses exports. Enquanto não entram,
reviver só sai por `/heal` do txAdmin, pelo `Revive` export de outro script ou
pelo respawn do próprio core. **Não é lacuna desta fase** — é o próximo
resource de saúde, quando você quiser.

## Verificação

```
[script:qbx_medical] txAdmin 8.1.2 integration enabled (Modern API)
Started resource qbx_medical
[SELFTEST] OK    recurso qbx_medical
[SELFTEST] OK    qbx_medical: export GetPlayerStatus registrado
[SELFTEST] resumo: 68/68 ok
```

O check do export usa uma chamada com `source=0` dentro de `pcall` e só falha
se o erro for `No such export` (não há jogador no selftest).

## Respawn (F4m)

O `qbx_medical` **não respawna sozinho**: ele só dispara
`qbx_medical:server:playerRespawned` (`server/main.lua:233`). Quem escuta e
executa o respawn é o **`qbx_ambulancejob`** — instalado na F4m junto com o
interior do Pillbox (`srv1_hospital_ipl`). Sem ele, morrer era permanente e o
`metadata.isdead` ficava travado em `true` no banco.

Regra do servidor: **desmaiado** (`LAST_STAND`) + revive → mantém inventário;
**morto** (`DEAD`) → respawn e os itens caem numa **bolsa no chão** (5 min)
(`CreateDropFromPlayer`, com `wipeInvOnRespawn = true`).

**F4n** mudou os dois lados: o revive de médico levanta **ferido** (vida 150,
lesões mantidas) e o respawn final vai para o **cemitério**, sem cama e sem
cobrança. O check-in do hospital é quem cura 100%. Ver
`f4n-morte-cemiterio.md`.
