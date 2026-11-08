-- 015-arrancada-car-wager.sql — aposta de carro (pink slip) em bateria 1x1
-- Aplicar: mariadb qbox < scripts/migrations/015-arrancada-car-wager.sql

CREATE TABLE IF NOT EXISTS srv1_car_wagers (
    id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
    run_id       INT UNSIGNED NOT NULL,
    event_id     INT UNSIGNED NOT NULL,
    entry_a      INT UNSIGNED NULL,
    entry_b      INT UNSIGNED NULL,
    plate_a      VARCHAR(15) NULL,
    plate_b      VARCHAR(15) NULL,
    status       VARCHAR(12) NOT NULL DEFAULT 'pending',
    winner_plate VARCHAR(15) NULL,
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    settled_at   DATETIME NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_run (run_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
