-- 006-arrancada-core.sql — nucleo da arrancada (evento, entrada, bateria, pontos, recorde)
-- Aplicar: mariadb qbox < scripts/migrations/006-arrancada-core.sql

CREATE TABLE IF NOT EXISTS srv1_drag_events (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    track       VARCHAR(32)  NOT NULL,
    mode        VARCHAR(16)  NOT NULL,
    class       VARCHAR(32)  NOT NULL DEFAULT 'livre',
    status      VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_by  VARCHAR(64)  NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    started_at  DATETIME     NULL,
    finished_at DATETIME     NULL,
    PRIMARY KEY (id),
    KEY idx_status (status),
    KEY idx_track (track)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_drag_entries (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id    INT UNSIGNED NOT NULL,
    citizenid   VARCHAR(64)  NOT NULL,
    name        VARCHAR(64)  NOT NULL,
    vehicle     VARCHAR(64)  NULL,
    dial_in     DECIMAL(7,3) NULL,
    seed        INT          NULL,
    status      VARCHAR(20)  NOT NULL DEFAULT 'confirmed',
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_event_citizen (event_id, citizenid),
    KEY idx_event (event_id),
    CONSTRAINT fk_entry_event FOREIGN KEY (event_id) REFERENCES srv1_drag_events (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_drag_runs (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id    INT UNSIGNED NOT NULL,
    round_no    INT          NOT NULL DEFAULT 1,
    entry_a     INT UNSIGNED NULL,
    entry_b     INT UNSIGNED NULL,
    winner      INT UNSIGNED NULL,
    et_a        DECIMAL(7,3) NULL,
    et_b        DECIMAL(7,3) NULL,
    rt_a        DECIMAL(7,3) NULL,
    rt_b        DECIMAL(7,3) NULL,
    trap_a      DECIMAL(7,2) NULL,
    trap_b      DECIMAL(7,2) NULL,
    status      VARCHAR(20)  NOT NULL DEFAULT 'scheduled',
    started_at  DATETIME     NULL,
    finished_at DATETIME     NULL,
    PRIMARY KEY (id),
    KEY idx_event_round (event_id, round_no),
    KEY idx_event_status (event_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_drag_points (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id    INT UNSIGNED NOT NULL,
    citizenid   VARCHAR(64)  NOT NULL,
    points      INT          NOT NULL DEFAULT 0,
    reason      VARCHAR(40)  NOT NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_citizen (citizenid),
    KEY idx_event (event_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS srv1_drag_records (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    track       VARCHAR(32)  NOT NULL,
    class       VARCHAR(32)  NOT NULL,
    citizenid   VARCHAR(64)  NOT NULL,
    name        VARCHAR(64)  NOT NULL,
    vehicle     VARCHAR(64)  NULL,
    et          DECIMAL(7,3) NOT NULL,
    trap        DECIMAL(7,2) NULL,
    rt          DECIMAL(7,3) NULL,
    run_id      INT UNSIGNED NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_track_class_et (track, class, et)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
