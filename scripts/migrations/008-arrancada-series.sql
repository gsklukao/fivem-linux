-- 008-arrancada-series.sql — campeonato por etapas
-- Aplicar: mariadb qbox < scripts/migrations/008-arrancada-series.sql

CREATE TABLE IF NOT EXISTS srv1_drag_series (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name        VARCHAR(64)  NOT NULL,
    track       VARCHAR(32)  NOT NULL,
    class       VARCHAR(32)  NOT NULL DEFAULT 'livre',
    status      VARCHAR(16)  NOT NULL DEFAULT 'open',
    created_by  VARCHAR(64)  NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    finished_at DATETIME     NULL,
    PRIMARY KEY (id),
    KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE srv1_drag_events
    ADD COLUMN IF NOT EXISTS series_id INT UNSIGNED NULL AFTER class,
    ADD COLUMN IF NOT EXISTS stage_no  INT NOT NULL DEFAULT 0 AFTER series_id,
    ADD KEY idx_series (series_id);
