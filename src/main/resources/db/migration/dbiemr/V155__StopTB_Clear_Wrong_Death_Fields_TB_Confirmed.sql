-- STOP-719: app 2.3.1 saved date_of_death = 1970-01-01 and reason_for_death = 'Tuberculosis'
-- (default values) for confirmed TB patients who did not die. App 2.4 sends these fields only
-- when the outcome is Died/Death. This clears the default values on old rows.
-- Only rows that match the app default are changed: outcome not Died/Death, date empty or
-- 1970-01-01, no place of death. Real deaths and any row with a real date or place are kept.
-- Changed rows are copied to bak_v155_tb_confirmed_cases first. Runs on central and laptops;
-- does nothing if the table does not exist.

SET @has_tbl = (SELECT COUNT(*) FROM information_schema.tables
                WHERE table_schema = 'db_iemr' AND table_name = 'tb_confirmed_cases');

SET @s = IF(@has_tbl = 1,
  'CREATE TABLE IF NOT EXISTS db_iemr.bak_v155_tb_confirmed_cases LIKE db_iemr.tb_confirmed_cases',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@has_tbl = 1,
  'INSERT IGNORE INTO db_iemr.bak_v155_tb_confirmed_cases
   SELECT * FROM db_iemr.tb_confirmed_cases
   WHERE COALESCE(treatment_outcome, '''') NOT IN (''Died'', ''Death'')
     AND (date_of_death IS NULL OR date_of_death = ''1970-01-01'')
     AND place_of_death IS NULL
     AND (date_of_death IS NOT NULL OR reason_for_death IS NOT NULL)',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@has_tbl = 1,
  'UPDATE db_iemr.tb_confirmed_cases
   SET date_of_death = NULL, reason_for_death = NULL
   WHERE COALESCE(treatment_outcome, '''') NOT IN (''Died'', ''Death'')
     AND (date_of_death IS NULL OR date_of_death = ''1970-01-01'')
     AND place_of_death IS NULL
     AND (date_of_death IS NOT NULL OR reason_for_death IS NOT NULL)',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;
