-- srv1_whatsapp — tabelas do app (idempotente).
-- O server/main.lua tambem cria tudo no start; este arquivo fica para
-- reinstalar/inspecionar sem subir o servidor.

CREATE TABLE IF NOT EXISTS srv1_wa_chats (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  a_citizenid VARCHAR(64) NOT NULL,
  b_citizenid VARCHAR(64) NOT NULL,
  a_name VARCHAR(60) NOT NULL,
  b_name VARCHAR(60) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pair (a_citizenid, b_citizenid),
  KEY idx_a (a_citizenid),
  KEY idx_b (b_citizenid),
  KEY idx_last (last_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS srv1_wa_messages (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  chat_id INT UNSIGNED NOT NULL,
  sender_citizenid VARCHAR(64) NOT NULL,
  body VARCHAR(1000) NOT NULL DEFAULT '',
  image_url VARCHAR(512) NOT NULL DEFAULT '',
  read_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_chat (chat_id, id),
  KEY idx_unread (chat_id, read_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
