-- 012-oficina-pecas.sql — desgaste/reparo de peças e histórico de compras
-- Aplicar: mariadb qbox < scripts/migrations/012-oficina-pecas.sql

ALTER TABLE srv1_drag_entries
    ADD COLUMN IF NOT EXISTS plate VARCHAR(15) NULL AFTER vehicle;

CREATE TABLE IF NOT EXISTS srv1_shop_purchases (
    id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    plate      VARCHAR(15)  NOT NULL,
    citizenid  VARCHAR(64)  NOT NULL,
    kind       VARCHAR(16)  NOT NULL,
    part       VARCHAR(16)  NOT NULL,
    amount     INT UNSIGNED NOT NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_plate (plate),
    KEY idx_citizen (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
