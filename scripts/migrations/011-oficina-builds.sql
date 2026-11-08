-- 011-oficina-builds.sql — build/tuning por placa (painel da oficina)
-- Aplicar: mariadb qbox < scripts/migrations/011-oficina-builds.sql

CREATE TABLE IF NOT EXISTS srv1_shop_builds (
    plate           VARCHAR(15) NOT NULL,
    citizenid       VARCHAR(64) NOT NULL,
    vehicle         VARCHAR(50) NOT NULL,
    engine_level    TINYINT NOT NULL DEFAULT 0,
    turbo           TINYINT NOT NULL DEFAULT 0,
    transmission    TINYINT NOT NULL DEFAULT 0,
    brakes          TINYINT NOT NULL DEFAULT 0,
    suspension      TINYINT NOT NULL DEFAULT 0,
    tires           VARCHAR(16) NOT NULL DEFAULT 'street',
    weight_reduction TINYINT NOT NULL DEFAULT 0,
    injection_map   VARCHAR(12) NOT NULL DEFAULT 'normal',
    wear            JSON NULL,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (plate),
    KEY idx_citizen (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
