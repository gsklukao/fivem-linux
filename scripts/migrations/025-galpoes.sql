-- 025 — galpoes compraveis (srv1_galpoes).
--
-- Nao mexe em qbx_properties: o galpao tem tabela propria e e registrado no
-- qbx_garages em tempo de execucao (mesmo mecanismo que qbx_properties usa).

CREATE TABLE IF NOT EXISTS `srv1_galpoes` (
    `id` VARCHAR(32) NOT NULL,
    `label` VARCHAR(80) NOT NULL,
    `owner` VARCHAR(64) DEFAULT NULL,
    `keyholders` LONGTEXT NOT NULL DEFAULT (JSON_ARRAY()),
    `price` INT NOT NULL DEFAULT 0,
    `door_x` DECIMAL(10,3) NOT NULL,
    `door_y` DECIMAL(10,3) NOT NULL,
    `door_z` DECIMAL(10,3) NOT NULL,
    `door_h` DECIMAL(6,2) NOT NULL DEFAULT 0,
    `garage_x` DECIMAL(10,3) NOT NULL,
    `garage_y` DECIMAL(10,3) NOT NULL,
    `garage_z` DECIMAL(10,3) NOT NULL,
    `garage_h` DECIMAL(6,2) NOT NULL DEFAULT 0,
    `slots` INT NOT NULL DEFAULT 8,
    `sold_at` DATETIME DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
