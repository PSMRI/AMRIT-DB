SET @needed = (SELECT COUNT(*) FROM information_schema.columns
               WHERE table_schema = 'db_iemr' AND table_name = 'tb_screening'
                 AND column_name IN ('sympotomatic', 'asymptomatic', 'visitCode', 'deleted', 'createdDate',
                                     'last_mod_date', 'cough_check', 'blood_check', 'fever_check',
                                     'rise_of_fever', 'loss_of_appetite', 'weight_check', 'sweats_check',
                                     'history_check', 'drugs_check', 'family_check', 'chest_pain',
                                     'shortness_of_breath', 'fatigue', 'others', 'failure_to_gain_weight',
                                     'decreased_activity_or_playfulness', 'referred_for_sputum_collection',
                                     'key_population_risk_factors'));
SET @has_visit = (SELECT COUNT(*) FROM information_schema.tables
                  WHERE table_schema = 'db_iemr' AND table_name = 't_benvisitdetail');
SET @ok = (@needed = 24) AND (@has_visit = 1);

SET @target = 'FROM db_iemr.tb_screening s
  WHERE s.deleted = 0
    AND s.sympotomatic IS NULL AND s.asymptomatic IS NULL
    AND s.visitCode IS NOT NULL
    AND TIME(s.createdDate) IN (''00:00:00'', ''18:30:00'')
    AND EXISTS (SELECT 1 FROM db_iemr.t_benvisitdetail v
                WHERE v.VisitCode = s.visitCode AND v.VisitCategory = ''Stop TB'')';

SET @any_yes = '(IFNULL(s.cough_check, 0) = 1 OR IFNULL(s.blood_check, 0) = 1 OR IFNULL(s.fever_check, 0) = 1
    OR IFNULL(s.rise_of_fever, 0) = 1 OR IFNULL(s.loss_of_appetite, 0) = 1 OR IFNULL(s.weight_check, 0) = 1
    OR IFNULL(s.sweats_check, 0) = 1 OR IFNULL(s.history_check, 0) = 1 OR IFNULL(s.drugs_check, 0) = 1
    OR IFNULL(s.family_check, 0) = 1 OR IFNULL(s.chest_pain, 0) = 1 OR IFNULL(s.shortness_of_breath, 0) = 1
    OR IFNULL(s.fatigue, 0) = 1 OR IFNULL(s.others, 0) = 1 OR IFNULL(s.failure_to_gain_weight, 0) = 1
    OR IFNULL(s.decreased_activity_or_playfulness, 0) = 1)';

SET @all_no = '(s.cough_check = 0 AND s.blood_check = 0 AND s.fever_check = 0 AND s.rise_of_fever = 0
    AND s.loss_of_appetite = 0 AND s.weight_check = 0 AND s.sweats_check = 0 AND s.history_check = 0
    AND s.drugs_check = 0 AND s.family_check = 0
    AND (s.referred_for_sputum_collection = 0
         OR (s.referred_for_sputum_collection = 1 AND s.key_population_risk_factors LIKE ''%PREGNANCY%'')))';

SET @s = IF(@ok, 'CREATE TABLE IF NOT EXISTS db_iemr.bak_v168_tb_screening LIKE db_iemr.tb_screening', 'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@ok,
  CONCAT('INSERT IGNORE INTO db_iemr.bak_v168_tb_screening SELECT s.* ', @target,
         ' AND (', @any_yes, ' OR ', @all_no, ')'),
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@ok,
  CONCAT('UPDATE db_iemr.tb_screening s SET s.sympotomatic = ''Yes'', s.last_mod_date = s.last_mod_date ',
         SUBSTRING(@target, LOCATE('WHERE', @target)), ' AND ', @any_yes),
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@ok,
  CONCAT('UPDATE db_iemr.tb_screening s SET s.asymptomatic = ''Yes'', s.last_mod_date = s.last_mod_date ',
         SUBSTRING(@target, LOCATE('WHERE', @target)), ' AND ', @all_no),
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;
