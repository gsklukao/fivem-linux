-- 017-oficina-tune.sql — ajuste fino por atributo (JSON) na build
-- Aplicar: mariadb qbox < scripts/migrations/017-oficina-tune.sql

ALTER TABLE srv1_shop_builds
    ADD COLUMN IF NOT EXISTS tune JSON NULL AFTER injection_map;
