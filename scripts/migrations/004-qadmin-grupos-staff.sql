-- 004-qadmin-grupos-staff.sql
-- Separa as permissoes do painel mri_Qadmin por nivel de seguranca.
--
-- Antes: existia so o grupo `god` (dono, todas as permissoes) e o comando
-- /staff criava grupos de staff VAZIOS (so `qadmin.open`), ou seja: moderador e
-- suporte abriam o painel e nao viam nada. O ACE `group.admin` era o unico
-- definido no server.cfg, entao `group.mod`/`group.support` nao existiam.
--
-- Agora: tres grupos de staff com o minimo necessario, ligados aos cargos do
-- servidor (`linked_principals`). Quem for promovido pelo painel recebe o ACE
-- do cargo; quem nao tem `group.admin` NAO herda os comandos de admin do Qbox.
--
--   god            -> todas (dono; master bypass)
--   staff_admin    -> group.admin    (operacao; sem grupos/permissoes/recursos/
--                                     ajustes/dev mode e sem apagar personagem)
--   staff_mod      -> group.mod      (moderacao; sem dinheiro/emprego/banco)
--   staff_support  -> group.support  (atendimento; leitura + revive/teleport)
--
-- Idempotente: pode rodar de novo. Aplicar:
--   mariadb qbox < $HOME/FIVEM/scripts/migrations/004-qadmin-grupos-staff.sql
--
-- Depois: restart do mri_Qadmin (o painel le os grupos no start) e restart do
-- servidor para o server.cfg (ACEs de group.mod/group.support).

-- 1. Higiene: a tabela aceitava duplicata (sem UNIQUE), e o `god` tinha 203
--    linhas para 119 permissoes. Deduplica e cria a chave que faltava.
CREATE TEMPORARY TABLE `_tmp_gp` AS
  SELECT MIN(`id`) AS `id` FROM `mri_qadmin_group_permissions` GROUP BY `group_id`, `permission`;
DELETE gp FROM `mri_qadmin_group_permissions` gp
  LEFT JOIN `_tmp_gp` t ON t.`id` = gp.`id` WHERE t.`id` IS NULL;
DROP TEMPORARY TABLE `_tmp_gp`;

SET @has_uq := (SELECT COUNT(*) FROM information_schema.statistics
  WHERE table_schema = DATABASE() AND table_name = 'mri_qadmin_group_permissions'
    AND index_name = 'uq_group_permission');
SET @sql := IF(@has_uq = 0,
  'ALTER TABLE `mri_qadmin_group_permissions` ADD UNIQUE KEY `uq_group_permission` (`group_id`, `permission`)',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. Grupos de staff (cria se nao existir, corrige rotulo/cargo se existir).
INSERT INTO `mri_qadmin_groups` (`id`, `label`, `description`) VALUES
  ('staff_admin',   'Admin do servidor', 'Operacao do dia a dia: moderacao, economia, empregos e veiculos. Sem grupos, permissoes, recursos, ajustes ou dev mode.'),
  ('staff_mod',     'Moderador',         'Moderacao: kick, warn, mute, freeze, spectate e reports. Sem dinheiro, empregos, banco de dados ou comandos de console.'),
  ('staff_support', 'Suporte',           'Atendimento: reports, revive, teleport ate o jogador e staff chat. Somente leitura no resto.')
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`), `description` = VALUES(`description`);

UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.admin"]'   WHERE `id` = 'staff_admin';
UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.mod"]'     WHERE `id` = 'staff_mod';
UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.support"]' WHERE `id` = 'staff_support';

-- 3. Permissoes (substitui o conjunto anterior de cada grupo).
DELETE FROM `mri_qadmin_group_permissions`
  WHERE `group_id` IN ('staff_admin', 'staff_mod', 'staff_support');

-- staff_support: 26 nos
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('staff_support', 'qadmin.open'),
('staff_support', 'qadmin.page.dashboard'),
('staff_support', 'qadmin.page.players'),
('staff_support', 'qadmin.page.reports'),
('staff_support', 'qadmin.page.staffchat'),
('staff_support', 'qadmin.page.livemap'),
('staff_support', 'qadmin.action.staff_chat_send'),
('staff_support', 'qadmin.action.staff_clock_in'),
('staff_support', 'qadmin.action.staff_clock_out'),
('staff_support', 'qadmin.action.staff_clothing'),
('staff_support', 'qadmin.action.toggle_duty'),
('staff_support', 'qadmin.action.manage_reports'),
('staff_support', 'qadmin.action.revive'),
('staff_support', 'qadmin.action.revive_self'),
('staff_support', 'qadmin.action.bring_player'),
('staff_support', 'qadmin.action.teleport_to_player'),
('staff_support', 'qadmin.action.teleport_back'),
('staff_support', 'qadmin.action.teleport_to_marker'),
('staff_support', 'qadmin.action.verify_player'),
('staff_support', 'qadmin.action.view_inventory'),
('staff_support', 'qadmin.action.open_inventory'),
('staff_support', 'qadmin.action.set_vital'),
('staff_support', 'qadmin.action.remove_stress'),
('staff_support', 'qadmin.action.copy_coords'),
('staff_support', 'qadmin.action.toggle_names'),
('staff_support', 'qadmin.action.tag');

-- staff_mod: 45 nos (inclui os do suporte)
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('staff_mod', 'qadmin.open'),
('staff_mod', 'qadmin.page.dashboard'),
('staff_mod', 'qadmin.page.players'),
('staff_mod', 'qadmin.page.reports'),
('staff_mod', 'qadmin.page.staffchat'),
('staff_mod', 'qadmin.page.livemap'),
('staff_mod', 'qadmin.action.staff_chat_send'),
('staff_mod', 'qadmin.action.staff_clock_in'),
('staff_mod', 'qadmin.action.staff_clock_out'),
('staff_mod', 'qadmin.action.staff_clothing'),
('staff_mod', 'qadmin.action.toggle_duty'),
('staff_mod', 'qadmin.action.manage_reports'),
('staff_mod', 'qadmin.action.revive'),
('staff_mod', 'qadmin.action.revive_self'),
('staff_mod', 'qadmin.action.bring_player'),
('staff_mod', 'qadmin.action.teleport_to_player'),
('staff_mod', 'qadmin.action.teleport_back'),
('staff_mod', 'qadmin.action.teleport_to_marker'),
('staff_mod', 'qadmin.action.verify_player'),
('staff_mod', 'qadmin.action.view_inventory'),
('staff_mod', 'qadmin.action.open_inventory'),
('staff_mod', 'qadmin.action.set_vital'),
('staff_mod', 'qadmin.action.remove_stress'),
('staff_mod', 'qadmin.action.copy_coords'),
('staff_mod', 'qadmin.action.toggle_names'),
('staff_mod', 'qadmin.action.tag'),
('staff_mod', 'qadmin.action.kick_player'),
('staff_mod', 'qadmin.action.warn_player'),
('staff_mod', 'qadmin.action.mute_player'),
('staff_mod', 'qadmin.action.freeze_player'),
('staff_mod', 'qadmin.action.spectate_player'),
('staff_mod', 'qadmin.action.toggle_cuffs'),
('staff_mod', 'qadmin.action.track_player'),
('staff_mod', 'qadmin.action.screen_capture'),
('staff_mod', 'qadmin.action.clear_chat'),
('staff_mod', 'qadmin.action.play_sound'),
('staff_mod', 'qadmin.action.toggle_blips'),
('staff_mod', 'qadmin.action.toggle_coords'),
('staff_mod', 'qadmin.action.goto_waypoint'),
('staff_mod', 'qadmin.action.teleport_to_coords'),
('staff_mod', 'qadmin.action.teleport_to_location'),
('staff_mod', 'qadmin.action.set_bucket'),
('staff_mod', 'qadmin.action.get_bucket'),
('staff_mod', 'qadmin.action.open_trunk'),
('staff_mod', 'qadmin.action.open_stash');

-- staff_admin: 101 nos (todas menos as 18 de seguranca)
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('staff_admin', 'qadmin.action.admincar'),
('staff_admin', 'qadmin.action.announcements'),
('staff_admin', 'qadmin.action.ban_player'),
('staff_admin', 'qadmin.action.blackout'),
('staff_admin', 'qadmin.action.bring_player'),
('staff_admin', 'qadmin.action.change_plate'),
('staff_admin', 'qadmin.action.change_time'),
('staff_admin', 'qadmin.action.change_vehicle_property'),
('staff_admin', 'qadmin.action.change_vehicle_state'),
('staff_admin', 'qadmin.action.change_weather'),
('staff_admin', 'qadmin.action.clear_chat'),
('staff_admin', 'qadmin.action.clear_inventory'),
('staff_admin', 'qadmin.action.clear_inventory_offline'),
('staff_admin', 'qadmin.action.clothing_menu'),
('staff_admin', 'qadmin.action.copy_coords'),
('staff_admin', 'qadmin.action.copy_inventory'),
('staff_admin', 'qadmin.action.delete_report'),
('staff_admin', 'qadmin.action.delete_vehicle'),
('staff_admin', 'qadmin.action.drunk_player'),
('staff_admin', 'qadmin.action.fire_gang'),
('staff_admin', 'qadmin.action.fire_job'),
('staff_admin', 'qadmin.action.fix_self_vehicle'),
('staff_admin', 'qadmin.action.fix_vehicle'),
('staff_admin', 'qadmin.action.fix_vehicle_for'),
('staff_admin', 'qadmin.action.freeze_player'),
('staff_admin', 'qadmin.action.get_bucket'),
('staff_admin', 'qadmin.action.give_car'),
('staff_admin', 'qadmin.action.give_item'),
('staff_admin', 'qadmin.action.give_item_all'),
('staff_admin', 'qadmin.action.give_money'),
('staff_admin', 'qadmin.action.goto_waypoint'),
('staff_admin', 'qadmin.action.info_admin'),
('staff_admin', 'qadmin.action.invisible'),
('staff_admin', 'qadmin.action.kick_player'),
('staff_admin', 'qadmin.action.kill_player'),
('staff_admin', 'qadmin.action.manage_reports'),
('staff_admin', 'qadmin.action.manage_vehicles'),
('staff_admin', 'qadmin.action.max_mods'),
('staff_admin', 'qadmin.action.modify_inventory'),
('staff_admin', 'qadmin.action.mute_player'),
('staff_admin', 'qadmin.action.noclip'),
('staff_admin', 'qadmin.action.open_inventory'),
('staff_admin', 'qadmin.action.open_stash'),
('staff_admin', 'qadmin.action.open_trunk'),
('staff_admin', 'qadmin.action.play_sound'),
('staff_admin', 'qadmin.action.refuel_vehicle'),
('staff_admin', 'qadmin.action.remove_money'),
('staff_admin', 'qadmin.action.remove_stress'),
('staff_admin', 'qadmin.action.revive'),
('staff_admin', 'qadmin.action.revive_all'),
('staff_admin', 'qadmin.action.revive_self'),
('staff_admin', 'qadmin.action.screen_capture'),
('staff_admin', 'qadmin.action.server_time'),
('staff_admin', 'qadmin.action.set_ammo'),
('staff_admin', 'qadmin.action.set_bucket'),
('staff_admin', 'qadmin.action.set_gang'),
('staff_admin', 'qadmin.action.set_job'),
('staff_admin', 'qadmin.action.set_passport'),
('staff_admin', 'qadmin.action.set_ped'),
('staff_admin', 'qadmin.action.set_vital'),
('staff_admin', 'qadmin.action.spawn_vehicle'),
('staff_admin', 'qadmin.action.spectate_player'),
('staff_admin', 'qadmin.action.staff_chat_send'),
('staff_admin', 'qadmin.action.staff_clock_in'),
('staff_admin', 'qadmin.action.staff_clock_out'),
('staff_admin', 'qadmin.action.staff_clothing'),
('staff_admin', 'qadmin.action.tag'),
('staff_admin', 'qadmin.action.teleport_back'),
('staff_admin', 'qadmin.action.teleport_to_coords'),
('staff_admin', 'qadmin.action.teleport_to_location'),
('staff_admin', 'qadmin.action.teleport_to_marker'),
('staff_admin', 'qadmin.action.teleport_to_player'),
('staff_admin', 'qadmin.action.toggle_blips'),
('staff_admin', 'qadmin.action.toggle_coords'),
('staff_admin', 'qadmin.action.toggle_cuffs'),
('staff_admin', 'qadmin.action.toggle_duty'),
('staff_admin', 'qadmin.action.toggle_laser'),
('staff_admin', 'qadmin.action.toggle_names'),
('staff_admin', 'qadmin.action.track_player'),
('staff_admin', 'qadmin.action.unban_player'),
('staff_admin', 'qadmin.action.update_vehicle_stock'),
('staff_admin', 'qadmin.action.verify_player'),
('staff_admin', 'qadmin.action.view_detailed_logs'),
('staff_admin', 'qadmin.action.view_inventory'),
('staff_admin', 'qadmin.action.view_player_identifiers'),
('staff_admin', 'qadmin.action.warn_player'),
('staff_admin', 'qadmin.commands'),
('staff_admin', 'qadmin.open'),
('staff_admin', 'qadmin.page.actions'),
('staff_admin', 'qadmin.page.commands'),
('staff_admin', 'qadmin.page.dashboard'),
('staff_admin', 'qadmin.page.items'),
('staff_admin', 'qadmin.page.livemap'),
('staff_admin', 'qadmin.page.livescreens'),
('staff_admin', 'qadmin.page.logs'),
('staff_admin', 'qadmin.page.players'),
('staff_admin', 'qadmin.page.reports'),
('staff_admin', 'qadmin.page.staffchat'),
('staff_admin', 'qadmin.page.staff_point'),
('staff_admin', 'qadmin.page.statistics'),
('staff_admin', 'qadmin.page.vehicles');

-- 4. Dono como master do painel (bypass total, inclusive grupos/permissoes).
--    Sem isso o painel fica sem master e sem ninguem em grupo: ninguem abre.
INSERT IGNORE INTO `mri_qadmin_masters` (`license`) VALUES
  ('license2:0123456789abcdef0123456789abcdef01234567');
