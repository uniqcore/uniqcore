-- ESX compatibility views (optional, READ-ONLY)
--
-- ESX scripts often read `users` / `owned_vehicles` directly. UniqCore keeps that data in `players` and
-- `player_vehicles`; these views give ESX scripts a read-only picture of them. xPlayer.identifier is the
-- citizenid, so `identifier` / `owner` are citizenids.
--
-- Scripts that WRITE to these tables (UPDATE users ..., INSERT INTO owned_vehicles ...) do not work on views.
-- `uq-migrate.py esx-scan` lists them; change those queries to players / player_vehicles.
--
-- If you still have the old ESX tables in the same database, rename them first (after the migration):
--   RENAME TABLE `users` TO `esx_users_old`, `owned_vehicles` TO `esx_owned_vehicles_old`;
-- Needs JSON_VALUE: MariaDB 10.5+ or MySQL 8.0.21+.

CREATE OR REPLACE VIEW `users` AS
SELECT
    p.`citizenid`                                                         AS `identifier`,
    p.`license`                                                           AS `license`,
    CONCAT('{"money":', COALESCE(JSON_VALUE(p.`money`, '$.cash'), 0),
           ',"bank":', COALESCE(JSON_VALUE(p.`money`, '$.bank'), 0),
           ',"black_money":', COALESCE(JSON_VALUE(p.`money`, '$.black_money'), 0), '}') AS `accounts`,
    'user'                                                                AS `group`,
    JSON_VALUE(p.`job`, '$.name')                                         AS `job`,
    COALESCE(JSON_VALUE(p.`job`, '$.grade.level'), 0)                     AS `job_grade`,
    JSON_VALUE(p.`charinfo`, '$.firstname')                               AS `firstname`,
    JSON_VALUE(p.`charinfo`, '$.lastname')                                AS `lastname`,
    JSON_VALUE(p.`charinfo`, '$.birthdate')                               AS `dateofbirth`,
    IF(JSON_VALUE(p.`charinfo`, '$.gender') = '1', 'f', 'm')              AS `sex`,
    JSON_VALUE(p.`charinfo`, '$.phone')                                   AS `phone_number`,
    p.`position`                                                          AS `position`,
    p.`inventory`                                                         AS `inventory`
FROM `players` p;

CREATE OR REPLACE VIEW `owned_vehicles` AS
SELECT
    v.`citizenid`        AS `owner`,
    v.`plate`            AS `plate`,
    v.`mods`             AS `vehicle`,
    IF(v.`state` = 1, 1, 0) AS `stored`,
    v.`garage`           AS `parking`,
    'car'                AS `type`,
    NULL                 AS `job`
FROM `player_vehicles` v;
