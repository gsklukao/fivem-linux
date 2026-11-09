-- 026 — gestão do evento: taxa de inscrição, premiação e pagamento pendente.
--
-- entry_fee/prize_pool ficam no evento (definidos pelo staff no painel).
-- srv1_drag_entries guarda o split pago na inscrição para estornar na mesma
-- fonte. srv1_drag_prizes guarda quem recebeu (ou tem a receber no caixa).

ALTER TABLE `srv1_drag_events`
    ADD COLUMN IF NOT EXISTS `entry_fee` INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS `prize_pool` INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS `prize_paid` TINYINT(1) NOT NULL DEFAULT 0;

ALTER TABLE `srv1_drag_entries`
    ADD COLUMN IF NOT EXISTS `cash_paid` INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS `bank_paid` INT NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS `srv1_drag_prizes` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `event_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(64) NOT NULL,
    `name` VARCHAR(64) NOT NULL,
    `place` TINYINT NOT NULL DEFAULT 1,
    `amount` INT NOT NULL DEFAULT 0,
    `status` VARCHAR(20) NOT NULL DEFAULT 'paid',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `paid_at` DATETIME DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `event_id` (`event_id`),
    KEY `citizenid` (`citizenid`),
    KEY `status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
