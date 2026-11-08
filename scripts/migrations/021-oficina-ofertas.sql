-- 021-oficina-ofertas.sql — ofertas (negociação) no mercado de carros
-- Aplicar: mariadb qbox < scripts/migrations/021-oficina-ofertas.sql

CREATE TABLE IF NOT EXISTS srv1_car_offers (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    listing_id      INT UNSIGNED NOT NULL,
    buyer_citizenid VARCHAR(64) NOT NULL,
    buyer_name      VARCHAR(64) NOT NULL,
    amount          INT UNSIGNED NOT NULL,
    status          VARCHAR(12) NOT NULL DEFAULT 'pending',
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_offer (listing_id, buyer_citizenid),
    KEY idx_listing (listing_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
