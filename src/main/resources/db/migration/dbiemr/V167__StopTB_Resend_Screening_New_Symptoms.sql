SET @has_cols = (SELECT COUNT(*) FROM information_schema.columns
                 WHERE table_schema = 'db_iemr' AND table_name = 'tb_screening'
                   AND column_name IN ('chest_pain', 'shortness_of_breath', 'fatigue', 'failure_to_gain_weight',
                                       'decreased_activity_or_playfulness', 'others', 'processed', 'visitCode'));
SET @has_sync = (SELECT COUNT(*) FROM information_schema.tables
                 WHERE table_schema = 'db_iemr' AND table_name = 'm_synctabledetail');
SET @has_visit = (SELECT COUNT(*) FROM information_schema.tables
                  WHERE table_schema = 'db_iemr' AND table_name = 't_benvisitdetail');

SET @s = IF(@has_visit = 1,
  'SET @vans = (SELECT COUNT(DISTINCT VanID) FROM db_iemr.t_benvisitdetail WHERE VanID IS NOT NULL)',
  'SET @vans = 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@has_sync = 1,
  'SET @in_sync = (SELECT COUNT(*) FROM db_iemr.m_synctabledetail
                   WHERE TableName = ''tb_screening'' AND VanColumnName LIKE ''%chest_pain%'')',
  'SET @in_sync = 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @ok = (@has_cols = 8) AND (@in_sync > 0) AND (@vans BETWEEN 1 AND 3)
          AND '${isCentralServer}' <> 'true';

SET @s = IF(@ok,
  'CREATE TABLE IF NOT EXISTS db_iemr.v167_resent_tb_screening (
     id BIGINT PRIMARY KEY,
     resent_at DATETIME DEFAULT CURRENT_TIMESTAMP)',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@ok,
  'INSERT IGNORE INTO db_iemr.v167_resent_tb_screening (id)
   SELECT s.id FROM db_iemr.tb_screening s
   WHERE s.visitCode IS NOT NULL
     AND s.processed = ''P''
     AND EXISTS (SELECT 1 FROM db_iemr.t_benvisitdetail v
                 WHERE v.VisitCode = s.visitCode AND v.VisitCategory = ''Stop TB'')
     AND (s.chest_pain IS NOT NULL OR s.shortness_of_breath IS NOT NULL OR s.fatigue IS NOT NULL
          OR s.failure_to_gain_weight IS NOT NULL OR s.decreased_activity_or_playfulness IS NOT NULL
          OR s.others IS NOT NULL)',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;

SET @s = IF(@ok,
  'UPDATE db_iemr.tb_screening s
   JOIN db_iemr.v167_resent_tb_screening r ON r.id = s.id
   SET s.processed = ''N''
   WHERE s.processed = ''P''',
  'DO 0');
PREPARE x FROM @s; EXECUTE x; DEALLOCATE PREPARE x;
