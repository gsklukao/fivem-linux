-- =============================================================================
-- 027-db-hardening — fecha as dividas estruturais do banco qbox
-- Aplicar UMA vez, pelo runner versionado:  fivem db migrate
-- (o runner registra a versao em schema_migrations; rodar de novo nao repete)
-- =============================================================================

-- 1) ox_inventory sem chave primaria (upstream so tem UNIQUE(owner,name)).
--    PK surrogate deixa o InnoDB sem row-id oculto e o dump/restore estavel.
ALTER TABLE `ox_inventory`
    ADD COLUMN `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT FIRST,
    ADD PRIMARY KEY (`id`);

-- 2) canal de chat do mri_Qadmin sem PK (log de staff, cresce por uso).
ALTER TABLE `mri_qadmin_chat`
    ADD COLUMN `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT FIRST,
    ADD PRIMARY KEY (`id`);

-- 3) npwd darkchat: (canal, usuario) e a chave natural; sem PK o par duplicava.
ALTER TABLE `npwd_darkchat_channel_members`
    ADD PRIMARY KEY (`channel_id`, `user_identifier`);

-- 4) players.money guarda JSON (qbx sombra: dinheiro, bank, crypto...).
--    TEXT tem teto de 64 KB e o personagem perde dinheiro ao estourar.
ALTER TABLE `players`
    MODIFY `money` LONGTEXT NOT NULL;

-- 5) contas de corporacao: AddAccountMoney do Renewed-Banking falha em
--    silencio quando a conta nao existe no cache do banco (multa nao cai).
INSERT IGNORE INTO `bank_accounts_new` (id, amount, transactions, auth, isFrozen, creator)
VALUES ('police',    0, '[]', '[]', 0, NULL),
       ('ambulance', 0, '[]', '[]', 0, NULL),
       ('mechanic',  0, '[]', '[]', 0, NULL),
       ('cardealer', 0, '[]', '[]', 0, NULL);
