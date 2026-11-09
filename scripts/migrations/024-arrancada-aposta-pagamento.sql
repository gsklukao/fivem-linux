-- 024 — aposta com origem do pagamento (dinheiro/banco).
--
-- O escrow guarda quanto saiu da mao e quanto saiu do banco para o estorno
-- devolver exatamente na mesma fonte (sem converter banco em especie).

ALTER TABLE `srv1_drag_bets`
    ADD COLUMN IF NOT EXISTS `cash_paid` INT UNSIGNED NOT NULL DEFAULT 0 AFTER `odds`,
    ADD COLUMN IF NOT EXISTS `bank_paid` INT UNSIGNED NOT NULL DEFAULT 0 AFTER `cash_paid`;
