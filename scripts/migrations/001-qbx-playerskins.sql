-- 001-qbx-playerskins.sql
-- Corrige o SCRIPT ERROR de boot/login do qbx_core 1.24.1:
--   @qbx_core/server/character.lua:38: qbx_core was unable to execute a query!
--   Query: SELECT * FROM playerskins WHERE citizenid = ? AND active = 1
--   Table 'qbox.playerskins' doesn't exist
--
-- O qbx_core consulta a tabela de skins (integração com illenium-appearance /
-- qb-clothing), mas nenhuma migration do core a cria. Sem resource de aparência
-- instalado, uma tabela vazia resolve: a consulta devolve 0 linhas em vez de
-- estourar erro de SQL a cada carregamento de personagem.
--
-- Aplicar:
--   mariadb qbox < $HOME/FIVEM/scripts/migrations/001-qbx-playerskins.sql

CREATE TABLE IF NOT EXISTS `playerskins` (
  `id`        INT          NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(50)  NOT NULL,
  `model`     VARCHAR(255) NOT NULL DEFAULT '',
  `skin`      LONGTEXT     NULL,
  `active`    TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (`id`),
  KEY `playerskins_citizenid_idx` (`citizenid`, `active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
