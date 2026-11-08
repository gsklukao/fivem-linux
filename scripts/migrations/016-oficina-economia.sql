-- 016-oficina-economia.sql — dono da oficina, caixa e extrato
-- Aplicar: mariadb qbox < scripts/migrations/016-oficina-economia.sql

CREATE TABLE IF NOT EXISTS srv1_shop_owners (
    shop_id    VARCHAR(16) NOT NULL,
    citizenid  VARCHAR(64) NOT NULL,
    owner_name VARCHAR(64) NOT NULL,
    balance    INT NOT NULL DEFAULT 0,
    bought_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (shop_id),
    UNIQUE KEY uq_citizen (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_shop_ledger (
    id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    shop_id    VARCHAR(16) NOT NULL,
    citizenid  VARCHAR(64) NOT NULL,
    kind       VARCHAR(16) NOT NULL,
    amount     INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_shop (shop_id, id),
    KEY idx_citizen (citizenid, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
