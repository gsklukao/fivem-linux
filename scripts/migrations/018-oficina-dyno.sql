-- 018-oficina-dyno.sql — resultado da última sessão de dinamômetro
-- Aplicar: mariadb qbox < scripts/migrations/018-oficina-dyno.sql

ALTER TABLE srv1_shop_builds
    ADD COLUMN IF NOT EXISTS dyno_hp  INT NULL,
    ADD COLUMN IF NOT EXISTS dyno_rpm INT NULL,
    ADD COLUMN IF NOT EXISTS dyno_at  DATETIME NULL;
