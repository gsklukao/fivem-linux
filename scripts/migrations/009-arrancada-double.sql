-- 009-arrancada-double.sql — chave de dupla eliminação
-- Aplicar: mariadb qbox < scripts/migrations/009-arrancada-double.sql

ALTER TABLE srv1_drag_runs
    ADD COLUMN IF NOT EXISTS bracket  VARCHAR(10) NOT NULL DEFAULT 'wb' AFTER status,
    ADD COLUMN IF NOT EXISTS is_reset TINYINT(1)  NOT NULL DEFAULT 0  AFTER bracket;
