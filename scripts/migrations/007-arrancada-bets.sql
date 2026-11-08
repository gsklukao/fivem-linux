-- 007-arrancada-bets.sql — apostas com escrow no servidor
-- Aplicar: mariadb qbox < scripts/migrations/007-arrancada-bets.sql

CREATE TABLE IF NOT EXISTS srv1_drag_bets (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id    INT UNSIGNED NOT NULL,
    run_id      INT UNSIGNED NOT NULL,
    citizenid   VARCHAR(64)  NOT NULL,
    name        VARCHAR(64)  NOT NULL,
    lane        CHAR(1)      NOT NULL,
    amount      INT UNSIGNED NOT NULL,
    odds        DECIMAL(5,2) NOT NULL DEFAULT 2.00,
    status      VARCHAR(20)  NOT NULL DEFAULT 'pending',
    payout      INT UNSIGNED NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    settled_at  DATETIME     NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_bet_run_citizen (run_id, citizenid),
    KEY idx_run_status (run_id, status),
    KEY idx_citizen_status (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
