# ADR-010 — runner de migração versionada e hardening do schema

- Data: 2026-11-10
- Status: aceita

## Contexto

O schema do banco `qbox` vinha de duas fontes sem controle: `CREATE TABLE IF NOT
EXISTS` de cada resource (no boot) e `scripts/migrations/NNN-*.sql` aplicadas à
mão, sem registro de quais já rodaram. Isso deixou três dívidas medidas em
10/11/2026:

- **3 tabelas sem PK** (`ox_inventory`, `mri_qadmin_chat`,
  `npwd_darkchat_channel_members`) — InnoDB cria row-id oculto, dump/restore
  instável e `ON DUPLICATE KEY` dependia de índice secundário.
- **3 collations convivendo** (34 `utf8mb4_unicode_ci`, 22
  `utf8mb4_uca1400_ai_ci`, 15 `utf8mb4_general_ci`) + 24 colunas com
  `COLLATE` explícito de origem. Qualquer `JOIN`/`=` entre grupos diferentes
  estoura `Illegal mix of collations (1267)`.
- `players.money` em `TEXT` (teto de 64 KB) guardando JSON de dinheiro.
- Conta de corporação criada à mão só para `police`; `AddAccountMoney` do
  Renewed-Banking falha em silêncio sem a linha em `bank_accounts_new`.

## Decisão

1. **Runner + registro**: `fivem db migrate` aplica `scripts/migrations/*.sql`
   em ordem e grava a versão em `schema_migrations` (version, checksum, origin,
   applied_at). Nunca repete. `--baseline NNN` marca as antigas como aplicadas
   num banco que já existia (foi o caso: `--baseline 026`).
2. **Convergência idempotente**: `fivem db collate` normaliza tabela e coluna
   para `utf8mb4_unicode_ci`, preservando `utf8mb4_bin` (payloads JSON de
   `player_vehicles`/`qbx_properties` são comparados binário de propósito).
   Roda quantas vezes quiser; só toca no que diverge.
3. **Retrato**: `fivem db verify` checa PK ausente, collation, colunas, FKs,
   drift de checksum das migrations e `CHECK TABLE`.
4. **Migration 027** fecha as dívidas: PK surrogate em `ox_inventory` e
   `mri_qadmin_chat`, PK natural `(channel_id, user_identifier)` no darkchat,
   `players.money` → `LONGTEXT`, e contas `police`/`ambulance`/`mechanic`/
   `cardealer` em `bank_accounts_new`.

## Consequências

- Schema agora tem um dono: mudança de banco entra como `028-*.sql`, nunca por
  `ALTER` avulso no terminal.
- `db migrate` recusa rodar em banco com schema e sem `schema_migrations` —
  obriga o `--baseline` explícito, que é onde se confere o que já existia.
- Num servidor novo o fluxo é: subir o server (resources criam as tabelas),
  `fivem db migrate`, `fivem db collate`, `fivem db verify`.
- A ordem do lote de `collate` importa: colunas explícitas primeiro (não
  derrubam FK), depois `CONVERT TO` com drop/recreate de FK **dentro do mesmo
  lote**. Um lote que morre no meio do `CONVERT` deixa FK derrubada — se
  acontecer, `fivem db verify` acusa `FKs: 0` e as definições estão nos `.sql`
  de `qbx_core`, `qbx_vehicles`, `qbx_properties`, `npwd` e `mri_Qadmin`.
- A-08 da auditoria segue aceito: o usuário `qbox` continua com `ALL
  PRIVILEGES` porque resources rodam `CREATE TABLE IF NOT EXISTS` no boot. O
  runner roda como root pelo socket local, sem senha em arquivo.
