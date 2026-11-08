-- 020-oficina-progressao.sql — XP e nível da oficina
-- Aplicar: mariadb qbox < scripts/migrations/020-oficina-progressao.sql

ALTER TABLE srv1_shop_owners
    ADD COLUMN IF NOT EXISTS xp    INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS level INT NOT NULL DEFAULT 1;
