/*
  Manual Adminer patch for non-Cass BADO positive nest IDs with three-digit
  tallies, e.g. BA33112 = GPS 33 + tally 112. Two-digit tallies remain valid.

  Source guards are pinned to the inspector metadata in Luke's 29 Nov 2026
  07:50 RDS export. This is not a general inspector installer. Preserve a fresh
  private backup, close inspector editors, select FIELD_2026_BADOatNZ, and run
  this entire file in one Adminer SQL command with Stop on error enabled.
  A changed source definition blocks the single atomic UPDATE. Never weaken
  its guards to force installation. Require PATCHED_4_VERIFIED and four
  receipt rows. Reopen entry forms, and try an intended entry afterward.

  The November 26 RESIGHTINGS inspector is patched in place: the archive's
  older RESIGHTINGS_hard.R is not installed over Mihai's newer definition.
  No schema or biological records are changed. Negative -BA33112 is still
  excluded because CAPTURES.nest_id varchar(7) cannot hold its eight chars.
*/
SET SESSION lock_wait_timeout = 15;
SET SESSION innodb_lock_wait_timeout = 15;

SELECT DATABASE() AS selected_database,
       VERSION() AS mariadb_version,
       (SELECT ENGINE FROM information_schema.TABLES
        WHERE TABLE_SCHEMA = 'FIELD_2026_BADOatNZ'
          AND TABLE_NAME = 'inspectors') AS inspectors_engine,
       (SELECT COUNT(*) FROM information_schema.TRIGGERS
        WHERE EVENT_OBJECT_SCHEMA = 'FIELD_2026_BADOatNZ'
          AND EVENT_OBJECT_TABLE = 'inspectors') AS visible_inspector_triggers;

-- Expect four source rows with source_match = 1. Other inspector rows are shown
-- for awareness and are not selected for the update.
SELECT table_name, comments, SHA2(inspector, 256) AS source_sha256,
       CASE
         WHEN table_name = 'CAPTURES'
          AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
          AND SHA2(inspector, 256) = 'ac4275042b11e23293940df50ca603a91edcc20b2ae78e33b33ad423a8a604be' THEN 1
         WHEN table_name = 'EGGS'
          AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
          AND SHA2(inspector, 256) = '8cfe158d50d1f16c6504bb532f18cd2a0f1f7639264a9512f455ae8251e68d1b' THEN 1
         WHEN table_name = 'NESTS'
          AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
          AND SHA2(inspector, 256) = '3f5c06b4a7b43b2c7ac9a9480e199ebf1e2deb2965d144653b9d44c6dee62492' THEN 1
         WHEN table_name = 'RESIGHTINGS'
          AND BINARY comments = BINARY 'updated on 211126'
          AND SHA2(inspector, 256) = '8df1fcc3f120e23de36545982d24e26f67a487932039216676e1bb5855273d16' THEN 1
         ELSE 0
       END AS source_match
FROM FIELD_2026_BADOatNZ.inspectors
ORDER BY table_name, comments;

-- One InnoDB statement changes the four guarded rows together or none.
UPDATE FIELD_2026_BADOatNZ.inspectors AS target
JOIN (
  SELECT COUNT(*) AS total_rows,
         SUM(table_name = 'CAPTURES'
           AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
           AND SHA2(inspector, 256) = 'ac4275042b11e23293940df50ca603a91edcc20b2ae78e33b33ad423a8a604be') AS captures_ready,
         SUM(table_name = 'EGGS'
           AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
           AND SHA2(inspector, 256) = '8cfe158d50d1f16c6504bb532f18cd2a0f1f7639264a9512f455ae8251e68d1b') AS eggs_ready,
         SUM(table_name = 'NESTS'
           AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
           AND SHA2(inspector, 256) = '3f5c06b4a7b43b2c7ac9a9480e199ebf1e2deb2965d144653b9d44c6dee62492') AS nests_ready,
         SUM(table_name = 'RESIGHTINGS'
           AND BINARY comments = BINARY 'updated on 211126'
           AND SHA2(inspector, 256) = '8df1fcc3f120e23de36545982d24e26f67a487932039216676e1bb5855273d16') AS resightings_ready
  FROM FIELD_2026_BADOatNZ.inspectors
) AS reviewed
  ON reviewed.total_rows = 10
 AND reviewed.captures_ready = 1
 AND reviewed.eggs_ready = 1
 AND reviewed.nests_ready = 1
 AND reviewed.resightings_ready = 1
SET target.inspector = CASE
  WHEN target.table_name = 'CAPTURES' THEN
    REPLACE(target.inspector,
      'noncr_pos <- "^BA[0-9]{4}$"',
      'noncr_pos <- "^BA[0-9]{4,5}$"')
  WHEN target.table_name = 'EGGS' THEN
    REPLACE(target.inspector,
      'legacy_pat <- "^(BA|WR|SN|BF)(0[1-9]|[1-9][0-9])(0[1-9]|[1-9][0-9])$"',
      'legacy_pat <- "^(BA(0[1-9]|[1-9][0-9])(0[1-9]|[1-9][0-9]|[1-9][0-9]{2})|(WR|SN|BF)(0[1-9]|[1-9][0-9]){2})$"')
  WHEN target.table_name = 'NESTS' THEN
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
      target.inspector,
      'noncr_bado_pat <- "^BA(0[1-9]|[1-9][0-9])(0[1-9]|[1-9][0-9])$"',
      'noncr_bado_pat <- "^BA(0[1-9]|[1-9][0-9])(0[1-9]|[1-9][0-9]|[1-9][0-9]{2})$"'),
      'Non-CR BADO nest_id must use BA + gps_id + sequence, e.g. BA0804.',
      'Non-CR BADO nest_id must use BA + two-digit gps_id + two- or three-digit sequence, e.g. BA0804 or BA33112.'),
      'id_pat <- "^([ABC]|BA)([0-9]{2})([0-9]{2})$"',
      'id_pat <- "^([ABC]|BA)([0-9]{2})([0-9]{2,3})$"'),
      'valid_current <- !is.na(z$nest_key) & grepl(id_pat, z$nest_key)',
      'valid_current <- !is.na(z$nest_key) & grepl(id_pat, z$nest_key) & (startsWith(z$nest_key, "BA") | nchar(z$nest_key) == 5L)'),
      'valid_existing <- !is.na(existing_raw$nest_key) & grepl(id_pat, existing_raw$nest_key)',
      'valid_existing <- !is.na(existing_raw$nest_key) & grepl(id_pat, existing_raw$nest_key) & (startsWith(existing_raw$nest_key, "BA") | nchar(existing_raw$nest_key) == 5L)'),
      'suggested_id <- if (next_tally <= 99L) {',
      'max_tally <- if (candidate$prefix == "BA") 999L else 99L; suggested_id <- if (next_tally <= max_tally) {'),
      'no unused two-digit tally remains for this GPS ID.',
      'no unused tally remains for this GPS ID.'),
      '# Both the observer/GPS code and running tally use two digits from 01 to 99.',
      '# The GPS code uses two digits. Non-CR BADO tallies may reach three digits,'),
      '# This includes currently deployed GPS ID 22, e.g. C2201 or BA2201.',
      '# e.g. BA33112 means GPS 33, tally 112; CR and WRYB retain two digits.')
  WHEN target.table_name = 'RESIGHTINGS' THEN
    REPLACE(REPLACE(REPLACE(
      target.inspector,
      'return(grepl(paste0("^-?", prefix_map[[species]], "[0-9]{4}$"), nest_id))',
      'if (species == "BADO") return(grepl("^BA[0-9]{4,5}$|^-BA[0-9]{4}$", nest_id)); return(grepl(paste0("^-?", prefix_map[[species]], "[0-9]{4}$"), nest_id))'),
      'grepl("^(^-?[ABC][0-9]{4}$)|(^-?(BA|WR|SN|BF)[0-9]{4}$)$", nest_id)',
      'grepl("^-?[ABC][0-9]{4}$|^BA[0-9]{4,5}$|^-BA[0-9]{4}$|^-?(WR|SN|BF)[0-9]{4}$", nest_id)'),
      'Non-CR nest_id values must use the species prefix plus four digits, e.g. BA0804 or -BA0804.',
      'Non-CR BADO nest_id values may use a two- or three-digit tally, e.g. BA0804 or BA33112; negative brood IDs retain four digits.')
  ELSE target.inspector END
WHERE DATABASE() = 'FIELD_2026_BADOatNZ'
  AND @@autocommit = 1
  AND @@in_transaction = 0
  AND (SELECT ENGINE FROM information_schema.TABLES
       WHERE TABLE_SCHEMA = 'FIELD_2026_BADOatNZ'
         AND TABLE_NAME = 'inspectors') = 'InnoDB'
  AND (SELECT COUNT(*) FROM information_schema.TRIGGERS
       WHERE EVENT_OBJECT_SCHEMA = 'FIELD_2026_BADOatNZ'
         AND EVENT_OBJECT_TABLE = 'inspectors') = 0
  AND ((target.table_name = 'CAPTURES'
        AND BINARY target.comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
        AND SHA2(target.inspector, 256) = 'ac4275042b11e23293940df50ca603a91edcc20b2ae78e33b33ad423a8a604be')
    OR (target.table_name = 'EGGS'
        AND BINARY target.comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
        AND SHA2(target.inspector, 256) = '8cfe158d50d1f16c6504bb532f18cd2a0f1f7639264a9512f455ae8251e68d1b')
    OR (target.table_name = 'NESTS'
        AND BINARY target.comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
        AND SHA2(target.inspector, 256) = '3f5c06b4a7b43b2c7ac9a9480e199ebf1e2deb2965d144653b9d44c6dee62492')
    OR (target.table_name = 'RESIGHTINGS'
        AND BINARY target.comments = BINARY 'updated on 211126'
        AND SHA2(target.inspector, 256) = '8df1fcc3f120e23de36545982d24e26f67a487932039216676e1bb5855273d16'));

-- Expect PATCHED_4_VERIFIED and four receipt rows. A guard failure changes
-- nothing; inspect the current live definitions before constructing a new patch.
SELECT CASE WHEN DATABASE() = 'FIELD_2026_BADOatNZ'
  AND COUNT(*) = 10
  AND SUM(table_name = 'CAPTURES'
    AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
    AND SHA2(inspector, 256) = '9a76bee97efc2d92380f21b7a053f7fe858643cef80e7f80125d964d32abe1a3') = 1
  AND SUM(table_name = 'EGGS'
    AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
    AND SHA2(inspector, 256) = 'ebd6187f923e73b3cef85ec7d3944e313d3e651b16a97494561ecc4fe49267b0') = 1
  AND SUM(table_name = 'NESTS'
    AND BINARY comments = BINARY 'LEH restored reviewed inspector archive 2026-11-08 hard'
    AND SHA2(inspector, 256) = '9bebb1070ff0e83e57babf460ff2354ba2b8e5e92fd3db6f9e4a01dc86e10c93') = 1
  AND SUM(table_name = 'RESIGHTINGS'
    AND BINARY comments = BINARY 'updated on 211126'
    AND SHA2(inspector, 256) = '0e94f36494a61e71bf80536fe6888f613b17f26c327493181b405fbbecf97a67') = 1
  THEN 'PATCHED_4_VERIFIED' ELSE 'BLOCKED_OR_UNEXPECTED_STATE' END AS patch_status
FROM FIELD_2026_BADOatNZ.inspectors;

SELECT table_name, comments, SHA2(inspector, 256) AS installed_sha256
FROM FIELD_2026_BADOatNZ.inspectors
WHERE (table_name = 'CAPTURES'
       AND SHA2(inspector, 256) = '9a76bee97efc2d92380f21b7a053f7fe858643cef80e7f80125d964d32abe1a3')
   OR (table_name = 'EGGS'
       AND SHA2(inspector, 256) = 'ebd6187f923e73b3cef85ec7d3944e313d3e651b16a97494561ecc4fe49267b0')
   OR (table_name = 'NESTS'
       AND SHA2(inspector, 256) = '9bebb1070ff0e83e57babf460ff2354ba2b8e5e92fd3db6f9e4a01dc86e10c93')
   OR (table_name = 'RESIGHTINGS'
       AND SHA2(inspector, 256) = '0e94f36494a61e71bf80536fe6888f613b17f26c327493181b405fbbecf97a67')
ORDER BY table_name;
