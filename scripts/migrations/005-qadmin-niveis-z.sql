-- 005-qadmin-niveis-z.sql
-- Niveis de permissao do painel mri_Qadmin com sufixo _Z<1..5>.
--
--   Z5 = Dono        (grupo `god`, id interno mantido: o resource recria `god`
--                    a cada boot com todas as permissoes — renomear o id
--                    criaria um grupo de acesso total orfao)
--   Z4 = Admin       (admin_Z4,   group.admin)   101 permissoes
--   Z3 = Coordenacao (coord_Z3,   group.coord)    51 permissoes
--   Z2 = Moderador   (mod_Z2,     group.mod)      45 permissoes
--   Z1 = Suporte     (support_Z1, group.support)  26 permissoes
--
-- Z1 < Z2 < Z3 < Z4 < Z5: cada nivel e subconjunto do de cima. O cargo
-- `group.coord` e definido no server.cfg (sem `admin`/`command`).
--
-- Idempotente. Aplicar:
--   mariadb qbox < $HOME/FIVEM/scripts/migrations/005-qadmin-niveis-z.sql
-- Depois: restart mri_Qadmin (le os grupos do banco).

-- 0. Higiene: `mri_qadmin_character_groups` tambem nao tinha UNIQUE e o
--    INSERT IGNORE do painel (e desta migration) duplicava o vinculo. Deduplica
--    e cria a chave (citizenid, group_id).
CREATE TEMPORARY TABLE `_tmp_cg` AS
  SELECT MIN(`id`) AS `id` FROM `mri_qadmin_character_groups` GROUP BY `citizenid`, `group_id`;
DELETE cg FROM `mri_qadmin_character_groups` cg
  LEFT JOIN `_tmp_cg` t ON t.`id` = cg.`id` WHERE t.`id` IS NULL;
DROP TEMPORARY TABLE `_tmp_cg`;

SET @has_uq_cg := (SELECT COUNT(*) FROM information_schema.statistics
  WHERE table_schema = DATABASE() AND table_name = 'mri_qadmin_character_groups'
    AND index_name = 'uq_character_group');
SET @sql_cg := IF(@has_uq_cg = 0,
  'ALTER TABLE `mri_qadmin_character_groups` ADD UNIQUE KEY `uq_character_group` (`citizenid`, `group_id`)',
  'DO 0');
PREPARE stmt_cg FROM @sql_cg; EXECUTE stmt_cg; DEALLOCATE PREPARE stmt_cg;

-- 1. Dono: rotulo Z5 (id `god` preservado de proposito).
UPDATE `mri_qadmin_groups`
   SET `label` = 'Dono_Z5',
       `description` = 'Acesso total (master). Grupo interno do resource; nao renomear o id.'
 WHERE `id` = 'god';

-- 2. Grupos por nivel.
INSERT INTO `mri_qadmin_groups` (`id`, `label`, `description`) VALUES
  ('admin_Z4',   'Admin_Z4',       'Operacao do dia a dia: moderacao, economia, empregos, veiculos, itens, logs. Sem grupos, permissoes, resources, ajustes, dev mode ou terminal.'),
  ('coord_Z3',   'Coordenacao_Z3', 'Moderacao completa + ban/unban, logs e identificadores. Sem dinheiro, empregos, veiculos, itens ou comandos de console.'),
  ('mod_Z2',     'Moderador_Z2',   'Moderacao: kick, warn, mute, freeze, spectate, cuffs e reports. Sem dinheiro, empregos, banco ou ban.'),
  ('support_Z1', 'Suporte_Z1',     'Atendimento: reports, revive, bring/teleport ate o jogador e staff chat. Somente leitura no resto.')
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`), `description` = VALUES(`description`);

UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.admin"]'   WHERE `id` = 'admin_Z4';
UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.coord"]'   WHERE `id` = 'coord_Z3';
UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.mod"]'     WHERE `id` = 'mod_Z2';
UPDATE `mri_qadmin_groups` SET `linked_principals` = '["group.support"]' WHERE `id` = 'support_Z1';

-- 3. Permissoes por nivel (substitui o conjunto anterior).
DELETE FROM `mri_qadmin_group_permissions`
 WHERE `group_id` IN ('admin_Z4', 'coord_Z3', 'mod_Z2', 'support_Z1');

-- support_Z1: 26 nos
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('support_Z1', 'qadmin.action.bring_player'),
('support_Z1', 'qadmin.action.copy_coords'),
('support_Z1', 'qadmin.action.manage_reports'),
('support_Z1', 'qadmin.action.open_inventory'),
('support_Z1', 'qadmin.action.remove_stress'),
('support_Z1', 'qadmin.action.revive'),
('support_Z1', 'qadmin.action.revive_self'),
('support_Z1', 'qadmin.action.set_vital'),
('support_Z1', 'qadmin.action.staff_chat_send'),
('support_Z1', 'qadmin.action.staff_clock_in'),
('support_Z1', 'qadmin.action.staff_clock_out'),
('support_Z1', 'qadmin.action.staff_clothing'),
('support_Z1', 'qadmin.action.tag'),
('support_Z1', 'qadmin.action.teleport_back'),
('support_Z1', 'qadmin.action.teleport_to_marker'),
('support_Z1', 'qadmin.action.teleport_to_player'),
('support_Z1', 'qadmin.action.toggle_duty'),
('support_Z1', 'qadmin.action.toggle_names'),
('support_Z1', 'qadmin.action.verify_player'),
('support_Z1', 'qadmin.action.view_inventory'),
('support_Z1', 'qadmin.open'),
('support_Z1', 'qadmin.page.dashboard'),
('support_Z1', 'qadmin.page.livemap'),
('support_Z1', 'qadmin.page.players'),
('support_Z1', 'qadmin.page.reports'),
('support_Z1', 'qadmin.page.staffchat');

-- mod_Z2: 45 nos (Z1 + moderacao)
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('mod_Z2', 'qadmin.action.bring_player'),
('mod_Z2', 'qadmin.action.clear_chat'),
('mod_Z2', 'qadmin.action.copy_coords'),
('mod_Z2', 'qadmin.action.freeze_player'),
('mod_Z2', 'qadmin.action.get_bucket'),
('mod_Z2', 'qadmin.action.goto_waypoint'),
('mod_Z2', 'qadmin.action.kick_player'),
('mod_Z2', 'qadmin.action.manage_reports'),
('mod_Z2', 'qadmin.action.mute_player'),
('mod_Z2', 'qadmin.action.open_inventory'),
('mod_Z2', 'qadmin.action.open_stash'),
('mod_Z2', 'qadmin.action.open_trunk'),
('mod_Z2', 'qadmin.action.play_sound'),
('mod_Z2', 'qadmin.action.remove_stress'),
('mod_Z2', 'qadmin.action.revive'),
('mod_Z2', 'qadmin.action.revive_self'),
('mod_Z2', 'qadmin.action.screen_capture'),
('mod_Z2', 'qadmin.action.set_bucket'),
('mod_Z2', 'qadmin.action.set_vital'),
('mod_Z2', 'qadmin.action.spectate_player'),
('mod_Z2', 'qadmin.action.staff_chat_send'),
('mod_Z2', 'qadmin.action.staff_clock_in'),
('mod_Z2', 'qadmin.action.staff_clock_out'),
('mod_Z2', 'qadmin.action.staff_clothing'),
('mod_Z2', 'qadmin.action.tag'),
('mod_Z2', 'qadmin.action.teleport_back'),
('mod_Z2', 'qadmin.action.teleport_to_coords'),
('mod_Z2', 'qadmin.action.teleport_to_location'),
('mod_Z2', 'qadmin.action.teleport_to_marker'),
('mod_Z2', 'qadmin.action.teleport_to_player'),
('mod_Z2', 'qadmin.action.toggle_blips'),
('mod_Z2', 'qadmin.action.toggle_coords'),
('mod_Z2', 'qadmin.action.toggle_cuffs'),
('mod_Z2', 'qadmin.action.toggle_duty'),
('mod_Z2', 'qadmin.action.toggle_names'),
('mod_Z2', 'qadmin.action.track_player'),
('mod_Z2', 'qadmin.action.verify_player'),
('mod_Z2', 'qadmin.action.view_inventory'),
('mod_Z2', 'qadmin.action.warn_player'),
('mod_Z2', 'qadmin.open'),
('mod_Z2', 'qadmin.page.dashboard'),
('mod_Z2', 'qadmin.page.livemap'),
('mod_Z2', 'qadmin.page.players'),
('mod_Z2', 'qadmin.page.reports'),
('mod_Z2', 'qadmin.page.staffchat');

-- coord_Z3: 51 nos (Z2 + ban/unban, logs, identificadores, reports)
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('coord_Z3', 'qadmin.action.ban_player'),
('coord_Z3', 'qadmin.action.bring_player'),
('coord_Z3', 'qadmin.action.clear_chat'),
('coord_Z3', 'qadmin.action.copy_coords'),
('coord_Z3', 'qadmin.action.delete_report'),
('coord_Z3', 'qadmin.action.freeze_player'),
('coord_Z3', 'qadmin.action.get_bucket'),
('coord_Z3', 'qadmin.action.goto_waypoint'),
('coord_Z3', 'qadmin.action.info_admin'),
('coord_Z3', 'qadmin.action.kick_player'),
('coord_Z3', 'qadmin.action.manage_reports'),
('coord_Z3', 'qadmin.action.mute_player'),
('coord_Z3', 'qadmin.action.open_inventory'),
('coord_Z3', 'qadmin.action.open_stash'),
('coord_Z3', 'qadmin.action.open_trunk'),
('coord_Z3', 'qadmin.action.play_sound'),
('coord_Z3', 'qadmin.action.remove_stress'),
('coord_Z3', 'qadmin.action.revive'),
('coord_Z3', 'qadmin.action.revive_self'),
('coord_Z3', 'qadmin.action.screen_capture'),
('coord_Z3', 'qadmin.action.set_bucket'),
('coord_Z3', 'qadmin.action.set_vital'),
('coord_Z3', 'qadmin.action.spectate_player'),
('coord_Z3', 'qadmin.action.staff_chat_send'),
('coord_Z3', 'qadmin.action.staff_clock_in'),
('coord_Z3', 'qadmin.action.staff_clock_out'),
('coord_Z3', 'qadmin.action.staff_clothing'),
('coord_Z3', 'qadmin.action.tag'),
('coord_Z3', 'qadmin.action.teleport_back'),
('coord_Z3', 'qadmin.action.teleport_to_coords'),
('coord_Z3', 'qadmin.action.teleport_to_location'),
('coord_Z3', 'qadmin.action.teleport_to_marker'),
('coord_Z3', 'qadmin.action.teleport_to_player'),
('coord_Z3', 'qadmin.action.toggle_blips'),
('coord_Z3', 'qadmin.action.toggle_coords'),
('coord_Z3', 'qadmin.action.toggle_cuffs'),
('coord_Z3', 'qadmin.action.toggle_duty'),
('coord_Z3', 'qadmin.action.toggle_names'),
('coord_Z3', 'qadmin.action.track_player'),
('coord_Z3', 'qadmin.action.unban_player'),
('coord_Z3', 'qadmin.action.verify_player'),
('coord_Z3', 'qadmin.action.view_inventory'),
('coord_Z3', 'qadmin.action.view_player_identifiers'),
('coord_Z3', 'qadmin.action.warn_player'),
('coord_Z3', 'qadmin.open'),
('coord_Z3', 'qadmin.page.dashboard'),
('coord_Z3', 'qadmin.page.livemap'),
('coord_Z3', 'qadmin.page.logs'),
('coord_Z3', 'qadmin.page.players'),
('coord_Z3', 'qadmin.page.reports'),
('coord_Z3', 'qadmin.page.staffchat');

-- admin_Z4: 101 nos (Z3 + economia, empregos, veiculos, itens)
INSERT INTO `mri_qadmin_group_permissions` (`group_id`, `permission`) VALUES
('admin_Z4', 'qadmin.action.admincar'),
('admin_Z4', 'qadmin.action.announcements'),
('admin_Z4', 'qadmin.action.ban_player'),
('admin_Z4', 'qadmin.action.blackout'),
('admin_Z4', 'qadmin.action.bring_player'),
('admin_Z4', 'qadmin.action.change_plate'),
('admin_Z4', 'qadmin.action.change_time'),
('admin_Z4', 'qadmin.action.change_vehicle_property'),
('admin_Z4', 'qadmin.action.change_vehicle_state'),
('admin_Z4', 'qadmin.action.change_weather'),
('admin_Z4', 'qadmin.action.clear_chat'),
('admin_Z4', 'qadmin.action.clear_inventory'),
('admin_Z4', 'qadmin.action.clear_inventory_offline'),
('admin_Z4', 'qadmin.action.clothing_menu'),
('admin_Z4', 'qadmin.action.copy_coords'),
('admin_Z4', 'qadmin.action.copy_inventory'),
('admin_Z4', 'qadmin.action.delete_report'),
('admin_Z4', 'qadmin.action.delete_vehicle'),
('admin_Z4', 'qadmin.action.drunk_player'),
('admin_Z4', 'qadmin.action.fire_gang'),
('admin_Z4', 'qadmin.action.fire_job'),
('admin_Z4', 'qadmin.action.fix_self_vehicle'),
('admin_Z4', 'qadmin.action.fix_vehicle'),
('admin_Z4', 'qadmin.action.fix_vehicle_for'),
('admin_Z4', 'qadmin.action.freeze_player'),
('admin_Z4', 'qadmin.action.get_bucket'),
('admin_Z4', 'qadmin.action.give_car'),
('admin_Z4', 'qadmin.action.give_item'),
('admin_Z4', 'qadmin.action.give_item_all'),
('admin_Z4', 'qadmin.action.give_money'),
('admin_Z4', 'qadmin.action.goto_waypoint'),
('admin_Z4', 'qadmin.action.info_admin'),
('admin_Z4', 'qadmin.action.invisible'),
('admin_Z4', 'qadmin.action.kick_player'),
('admin_Z4', 'qadmin.action.kill_player'),
('admin_Z4', 'qadmin.action.manage_reports'),
('admin_Z4', 'qadmin.action.manage_vehicles'),
('admin_Z4', 'qadmin.action.max_mods'),
('admin_Z4', 'qadmin.action.modify_inventory'),
('admin_Z4', 'qadmin.action.mute_player'),
('admin_Z4', 'qadmin.action.noclip'),
('admin_Z4', 'qadmin.action.open_inventory'),
('admin_Z4', 'qadmin.action.open_stash'),
('admin_Z4', 'qadmin.action.open_trunk'),
('admin_Z4', 'qadmin.action.play_sound'),
('admin_Z4', 'qadmin.action.refuel_vehicle'),
('admin_Z4', 'qadmin.action.remove_money'),
('admin_Z4', 'qadmin.action.remove_stress'),
('admin_Z4', 'qadmin.action.revive'),
('admin_Z4', 'qadmin.action.revive_all'),
('admin_Z4', 'qadmin.action.revive_self'),
('admin_Z4', 'qadmin.action.screen_capture'),
('admin_Z4', 'qadmin.action.server_time'),
('admin_Z4', 'qadmin.action.set_ammo'),
('admin_Z4', 'qadmin.action.set_bucket'),
('admin_Z4', 'qadmin.action.set_gang'),
('admin_Z4', 'qadmin.action.set_job'),
('admin_Z4', 'qadmin.action.set_passport'),
('admin_Z4', 'qadmin.action.set_ped'),
('admin_Z4', 'qadmin.action.set_vital'),
('admin_Z4', 'qadmin.action.spawn_vehicle'),
('admin_Z4', 'qadmin.action.spectate_player'),
('admin_Z4', 'qadmin.action.staff_chat_send'),
('admin_Z4', 'qadmin.action.staff_clock_in'),
('admin_Z4', 'qadmin.action.staff_clock_out'),
('admin_Z4', 'qadmin.action.staff_clothing'),
('admin_Z4', 'qadmin.action.tag'),
('admin_Z4', 'qadmin.action.teleport_back'),
('admin_Z4', 'qadmin.action.teleport_to_coords'),
('admin_Z4', 'qadmin.action.teleport_to_location'),
('admin_Z4', 'qadmin.action.teleport_to_marker'),
('admin_Z4', 'qadmin.action.teleport_to_player'),
('admin_Z4', 'qadmin.action.toggle_blips'),
('admin_Z4', 'qadmin.action.toggle_coords'),
('admin_Z4', 'qadmin.action.toggle_cuffs'),
('admin_Z4', 'qadmin.action.toggle_duty'),
('admin_Z4', 'qadmin.action.toggle_laser'),
('admin_Z4', 'qadmin.action.toggle_names'),
('admin_Z4', 'qadmin.action.track_player'),
('admin_Z4', 'qadmin.action.unban_player'),
('admin_Z4', 'qadmin.action.update_vehicle_stock'),
('admin_Z4', 'qadmin.action.verify_player'),
('admin_Z4', 'qadmin.action.view_detailed_logs'),
('admin_Z4', 'qadmin.action.view_inventory'),
('admin_Z4', 'qadmin.action.view_player_identifiers'),
('admin_Z4', 'qadmin.action.warn_player'),
('admin_Z4', 'qadmin.commands'),
('admin_Z4', 'qadmin.open'),
('admin_Z4', 'qadmin.page.actions'),
('admin_Z4', 'qadmin.page.commands'),
('admin_Z4', 'qadmin.page.dashboard'),
('admin_Z4', 'qadmin.page.items'),
('admin_Z4', 'qadmin.page.livemap'),
('admin_Z4', 'qadmin.page.livescreens'),
('admin_Z4', 'qadmin.page.logs'),
('admin_Z4', 'qadmin.page.players'),
('admin_Z4', 'qadmin.page.reports'),
('admin_Z4', 'qadmin.page.staffchat'),
('admin_Z4', 'qadmin.page.staff_point'),
('admin_Z4', 'qadmin.page.statistics'),
('admin_Z4', 'qadmin.page.vehicles');

-- 4. Remove os ids antigos (staff_admin/staff_mod/staff_support). O cargo agora
--    e o grupo _Z; quem estava neles perde o vinculo (FK ON DELETE CASCADE).
DELETE FROM `mri_qadmin_groups`
 WHERE `id` IN ('staff_admin', 'staff_mod', 'staff_support');

-- 5. Dono: personagem no grupo Z5 (alem do master bypass).
INSERT IGNORE INTO `mri_qadmin_character_groups` (`citizenid`, `group_id`)
SELECT `citizenid`, 'god' FROM `players`
 WHERE `license` = 'license2:0123456789abcdef0123456789abcdef01234567';

-- 6. Garante o master (bypass total, inclusive grupos/permissoes).
INSERT IGNORE INTO `mri_qadmin_masters` (`license`) VALUES
  ('license2:0123456789abcdef0123456789abcdef01234567');
