-- 014-oficina-mercado.sql — anúncios de carros entre jogadores
-- Aplicar: mariadb qbox < scripts/migrations/014-oficina-mercado.sql

CREATE TABLE IF NOT EXISTS srv1_car_market (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    plate           VARCHAR(15)  NOT NULL,
    seller_citizenid VARCHAR(64) NOT NULL,
    seller_name     VARCHAR(64)  NOT NULL,
    vehicle         VARCHAR(50)  NOT NULL,
    price           INT UNSIGNED NOT NULL,
    description     VARCHAR(120) NULL,
    status          VARCHAR(12)  NOT NULL DEFAULT 'active',
    buyer_citizenid VARCHAR(64)  NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    sold_at         DATETIME     NULL,
    PRIMARY KEY (id),
    KEY idx_status (status),
    KEY idx_plate (plate),
    KEY idx_seller (seller_citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
