-- srv1_instagram — tabelas do app (idempotente).
-- O server/main.lua tambem cria tudo no start; este arquivo fica para
-- reinstalar/inspecionar sem subir o servidor.

CREATE TABLE IF NOT EXISTS srv1_ig_posts (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  citizenid VARCHAR(64) NOT NULL,
  author_name VARCHAR(60) NOT NULL,
  content VARCHAR(300) NOT NULL DEFAULT '',
  image_url VARCHAR(512) NOT NULL DEFAULT '',
  deleted TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_author (citizenid),
  KEY idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS srv1_ig_likes (
  post_id INT UNSIGNED NOT NULL,
  citizenid VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (post_id, citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS srv1_ig_comments (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  post_id INT UNSIGNED NOT NULL,
  citizenid VARCHAR(64) NOT NULL,
  author_name VARCHAR(60) NOT NULL,
  content VARCHAR(300) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_post (post_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
