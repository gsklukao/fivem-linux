-- 003-cnh-licenca-sincronia.sql
-- F4c.1: "RG nasce, CNH só na prefeitura".
--
-- Antes desta migration o qbx_core nascia com `licences.driver = true` e o
-- patch do F4f devolvia `driver_license` no starterItems — ou seja, TODO
-- personagem nascia habilitado, e o metadata ficava com duas verdades:
--   * metadata.licences.driver  (permissao, lida pelo qbx_cityhall,
--     qbx_police /grantlicense e pelo bridge de licencas do ox_inventory);
--   * metadata.cnh              (o documento em si, criado por
--     srv1_documentos:EnsureCNH e impresso pelo qbx_idcard).
--
-- Regra a partir daqui: quem manda e `metadata.cnh`. `licences.driver` passa a
-- ser ESPELHO disso (o srv1_documentos sincroniza em EnsureCNH/RevokeCNH).
-- Esta migration corrige quem ja existe:
--   * tem metadata.cnh  -> licences.driver = true
--   * nao tem           -> licences.driver = false (vai na prefeitura tirar)
--
-- ATENCAO: personagem criado antes da correcao (nascia habilitado por bug)
-- PERDE a habilitacao aqui. E o comportamento desejado: a licenca era um
-- efeito colateral do patch, nao uma escolha do jogador.
--
-- Backup antes de aplicar:
--   /opt/fivem/backups/db/qbox-AAAAMMDD-HHMMSS.sql.gz
-- Aplicar:
--   mariadb qbox < $HOME/FIVEM/scripts/migrations/003-cnh-licenca-sincronia.sql
--
-- Valor gravado e boolean JSON de verdade (o Lua compara com `== true`; se
-- virar 1 numerico o ox_inventory/qbx_cityhall recusam a licenca).

UPDATE `players`
SET `metadata` = JSON_SET(
    `metadata`,
    '$.licences.driver',
    JSON_EXTRACT(
        CASE
            WHEN JSON_TYPE(JSON_EXTRACT(`metadata`, '$.cnh')) = 'OBJECT' THEN 'true'
            ELSE 'false'
        END,
        '$'
    )
)
WHERE `metadata` IS NOT NULL
  AND JSON_EXTRACT(`metadata`, '$.licences') IS NOT NULL;

-- Conferencia (deve devolver 0 linhas):
--   SELECT citizenid,
--          JSON_TYPE(JSON_EXTRACT(metadata,'$.cnh'))        AS cnh,
--          JSON_EXTRACT(metadata,'$.licences.driver')       AS driver
--   FROM players
--   WHERE (JSON_TYPE(JSON_EXTRACT(metadata,'$.cnh')) = 'OBJECT')
--      <> (JSON_EXTRACT(metadata,'$.licences.driver') = TRUE);
