-- 010-arrancada-traces.sql — telemetria por bateria (replay e análise)
-- Aplicar: mariadb qbox < scripts/migrations/010-arrancada-traces.sql

CREATE TABLE IF NOT EXISTS srv1_drag_traces (
    id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    run_id     INT UNSIGNED NOT NULL,
    event_id   INT UNSIGNED NOT NULL,
    entry_id   INT UNSIGNED NULL,
    lane       CHAR(1)      NOT NULL,
    samples    INT          NOT NULL DEFAULT 0,
    data       LONGTEXT     NOT NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_run (run_id),
    KEY idx_entry (entry_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
