-- 013-oficina-reputacao.sql — reputação de piloto/carro e histórico
-- Aplicar: mariadb qbox < scripts/migrations/013-oficina-reputacao.sql

CREATE TABLE IF NOT EXISTS srv1_driver_stats (
    citizenid VARCHAR(64) NOT NULL,
    races     INT NOT NULL DEFAULT 0,
    wins      INT NOT NULL DEFAULT 0,
    records   INT NOT NULL DEFAULT 0,
    best_et   DECIMAL(7,3) NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_car_stats (
    plate     VARCHAR(15) NOT NULL,
    races     INT NOT NULL DEFAULT 0,
    wins      INT NOT NULL DEFAULT 0,
    records   INT NOT NULL DEFAULT 0,
    best_et   DECIMAL(7,3) NULL,
    owners    INT NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (plate)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_car_history (
    id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    plate     VARCHAR(15) NOT NULL,
    citizenid VARCHAR(64) NOT NULL,
    kind      VARCHAR(16) NOT NULL,
    detail    VARCHAR(120) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_plate (plate, id),
    KEY idx_citizen (citizenid, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
