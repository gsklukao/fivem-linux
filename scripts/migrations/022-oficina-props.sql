-- 022-oficina-props.sql — props colocados pelo dono no terreno da oficina
-- Aplicar: mariadb qbox < scripts/migrations/022-oficina-props.sql

CREATE TABLE IF NOT EXISTS srv1_workshop_props (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    shop_id         VARCHAR(16) NOT NULL,
    owner_citizenid VARCHAR(64) NOT NULL,
    kind            VARCHAR(16) NOT NULL,
    model           VARCHAR(40) NOT NULL,
    x               DOUBLE NOT NULL,
    y               DOUBLE NOT NULL,
    z               DOUBLE NOT NULL,
    heading         DOUBLE NOT NULL DEFAULT 0,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_shop (shop_id, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
