-- 019-oficina-estoque.sql — estoque de peças por oficina
-- Aplicar: mariadb qbox < scripts/migrations/019-oficina-estoque.sql

CREATE TABLE IF NOT EXISTS srv1_shop_stock (
    shop_id VARCHAR(16) NOT NULL,
    part    VARCHAR(16) NOT NULL,
    qty     INT NOT NULL DEFAULT 0,
    PRIMARY KEY (shop_id, part)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
