# F4e — Banco/ATM (`Renewed-Banking`)

Status: **concluída em 01/11/2026** (falta teste com jogador: abrir caixa,
depositar, transferir, multa caindo na conta da corporação).

## Por que este

O Qbox não tem resource de banco oficial. O `qbx_police` já assumia
`Renewed-Banking` no código de multa (`addAccountMoney('police', amount)`), e
o patch `patches/qbx_police-f4d-multas.patch` foi escrito exatamente para
funcionar com ou sem ele. Instalar fecha o ciclo: multa descontada do jogador
e depositada na corporação.

## Ficha

| Item | Valor |
|---|---|
| Origem | `Renewed-Scripts/Renewed-Banking` **v2.1.4** (release zip) |
| Pacote | `/opt/fivem/packages/Renewed-Banking.zip` (SHA em `SHA256SUMS`) |
| Pasta | `[standalone]/Renewed-Banking` (**não renomear**: a NUI checa o nome) |
| Tabelas | `bank_accounts_new`, `player_transactions` (`Renewed-Banking.sql`) |
| Depende | `ox_lib`, `oxmysql`, `qbx_core` — **ensure depois do `qbx_core`** |
| Patch | `patches/Renewed-Banking-f4e-locale.patch` (`locales/pt-br.json`) |

## Ordem e locale

Mesmo problema do `ox_doorlock`: o framework é detectado no load
(`server/framework.lua`), então antes do `qbx_core` ele cai em `Unknown`.

O upstream só traz `locales/pt.json` (pt-PT) e o servidor roda
`setr ox:locale "pt-br"` — sem o `pt-br.json` a interface do banco mostra
chave crua. As 92 chaves foram traduzidas (`pt-br.json`, mesmas chaves do
`en.json`).

## Conta da corporação

`AddAccountMoney` só funciona se a conta já existe no cache
(`cachedAccounts`). A conta `police` foi criada direto no banco:

```sql
INSERT INTO bank_accounts_new (id, amount, transactions, auth, isFrozen, creator)
VALUES ('police', 0, '[]', '[]', 0, NULL);
```

Sem ela a multa continua sendo cobrada do jogador e o repasse falha em
silêncio (o patch já trata o retorno). Contas de outras corporações
(`ambulance`, `mechanic`, ...) seguem o mesmo padrão quando os jobs entrarem.

Desde 10/11/2026 isso está na migration `027-db-hardening.sql`, que semeia
`police`, `ambulance`, `mechanic` e `cardealer` com `INSERT IGNORE`
(`fivem db migrate`). Aplicar a migration num banco novo; o `INSERT` manual
acima fica só como referência.

## Verificação

`srv1_selftest` → **56/56 ok** (inclui `recurso ox_doorlock` e as portas 13/14/15).
