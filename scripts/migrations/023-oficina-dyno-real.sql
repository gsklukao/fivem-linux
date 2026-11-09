-- 023 — dinamometro com curva medida de verdade.
--
-- Antes o painel desenhava uma curva simulada (seno da potencia de tabela).
-- Agora cada medição grava a curva real do pull em dyno_curve e o hp anterior
-- em dyno_prev_hp, para o painel mostrar exatamente o que foi medido.
--
-- Rodar uma vez no banco `qbox`:
--   mysql -D qbox < scripts/migrations/023-oficina-dyno-real.sql

ALTER TABLE `srv1_shop_builds`
    ADD COLUMN IF NOT EXISTS `dyno_curve` LONGTEXT NULL AFTER `dyno_at`,
    ADD COLUMN IF NOT EXISTS `dyno_prev_hp` INT NULL AFTER `dyno_curve`,
    ADD COLUMN IF NOT EXISTS `dyno_max_rpm` INT NULL AFTER `dyno_prev_hp`;
