-- Stop TB symptomatic screening (tb_screening):
--   eptb_symptoms: EPTB symptoms (JSON array, like key_population_risk_factors) captured when "Others" = Yes (STOP-925)
--   tb_treatment_completion_duration / _unit: treatment completion duration (e.g. 6 Months) when History of TB = Yes
USE db_iemr;

SET @schema_name = 'db_iemr';

SET @tbl_name = 'tb_screening';
SET @col_name = 'eptb_symptoms';
SET @col_def = 'TEXT NULL';
SET @tbl_exists = 0;
SET @col_exists = 0;
PREPARE chk_tbl FROM 'SELECT COUNT(*) INTO @tbl_exists FROM information_schema.tables WHERE table_schema = ? AND table_name = ?';
EXECUTE chk_tbl USING @schema_name, @tbl_name;
DEALLOCATE PREPARE chk_tbl;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@tbl_exists > 0 AND @col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' ', @col_def),
IF(@tbl_exists = 0,
CONCAT('SELECT ''', @tbl_name, ' does not exist'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists''')
)
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Register the column for van <-> server sync
SET @sync_tbl_exists = (SELECT COUNT(*) FROM information_schema.tables
                        WHERE table_schema = 'db_iemr' AND table_name = 'm_synctabledetail');

SET @sync_id = NULL;
SET @sql = IF(@sync_tbl_exists > 0,
"SELECT MIN(SyncTableDetailID) INTO @sync_id FROM db_iemr.m_synctabledetail
  WHERE TableName = 'tb_screening'
    AND CONCAT(',', VanColumnName, ',') NOT LIKE '%,eptb_symptoms,%'
    AND CONCAT(',', ServerColumnName, ',') NOT LIKE '%,eptb_symptoms,%'",
"SELECT 'm_synctabledetail does not exist - eptb_symptoms sync registration skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql = IF(@sync_id IS NOT NULL,
"UPDATE db_iemr.m_synctabledetail
    SET VanColumnName    = CONCAT(VanColumnName, ',eptb_symptoms'),
        ServerColumnName = CONCAT(ServerColumnName, ',eptb_symptoms')
  WHERE SyncTableDetailID = @sync_id",
"SELECT 'tb_screening sync row missing or eptb_symptoms already registered - skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @tbl_name = 'tb_screening';
SET @col_name = 'tb_treatment_completion_duration';
SET @col_def = 'INT NULL';
SET @tbl_exists = 0;
SET @col_exists = 0;
PREPARE chk_tbl FROM 'SELECT COUNT(*) INTO @tbl_exists FROM information_schema.tables WHERE table_schema = ? AND table_name = ?';
EXECUTE chk_tbl USING @schema_name, @tbl_name;
DEALLOCATE PREPARE chk_tbl;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@tbl_exists > 0 AND @col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' ', @col_def),
IF(@tbl_exists = 0,
CONCAT('SELECT ''', @tbl_name, ' does not exist'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists''')
)
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Register the column for van <-> server sync
SET @sync_tbl_exists = (SELECT COUNT(*) FROM information_schema.tables
                        WHERE table_schema = 'db_iemr' AND table_name = 'm_synctabledetail');

SET @sync_id = NULL;
SET @sql = IF(@sync_tbl_exists > 0,
"SELECT MIN(SyncTableDetailID) INTO @sync_id FROM db_iemr.m_synctabledetail
  WHERE TableName = 'tb_screening'
    AND CONCAT(',', VanColumnName, ',') NOT LIKE '%,tb_treatment_completion_duration,%'
    AND CONCAT(',', ServerColumnName, ',') NOT LIKE '%,tb_treatment_completion_duration,%'",
"SELECT 'm_synctabledetail does not exist - tb_treatment_completion_duration sync registration skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql = IF(@sync_id IS NOT NULL,
"UPDATE db_iemr.m_synctabledetail
    SET VanColumnName    = CONCAT(VanColumnName, ',tb_treatment_completion_duration'),
        ServerColumnName = CONCAT(ServerColumnName, ',tb_treatment_completion_duration')
  WHERE SyncTableDetailID = @sync_id",
"SELECT 'tb_screening sync row missing or tb_treatment_completion_duration already registered - skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @tbl_name = 'tb_screening';
SET @col_name = 'tb_treatment_completion_duration_unit';
SET @col_def = 'VARCHAR(20) NULL';
SET @tbl_exists = 0;
SET @col_exists = 0;
PREPARE chk_tbl FROM 'SELECT COUNT(*) INTO @tbl_exists FROM information_schema.tables WHERE table_schema = ? AND table_name = ?';
EXECUTE chk_tbl USING @schema_name, @tbl_name;
DEALLOCATE PREPARE chk_tbl;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@tbl_exists > 0 AND @col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' ', @col_def),
IF(@tbl_exists = 0,
CONCAT('SELECT ''', @tbl_name, ' does not exist'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists''')
)
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Register the column for van <-> server sync
SET @sync_tbl_exists = (SELECT COUNT(*) FROM information_schema.tables
                        WHERE table_schema = 'db_iemr' AND table_name = 'm_synctabledetail');

SET @sync_id = NULL;
SET @sql = IF(@sync_tbl_exists > 0,
"SELECT MIN(SyncTableDetailID) INTO @sync_id FROM db_iemr.m_synctabledetail
  WHERE TableName = 'tb_screening'
    AND CONCAT(',', VanColumnName, ',') NOT LIKE '%,tb_treatment_completion_duration_unit,%'
    AND CONCAT(',', ServerColumnName, ',') NOT LIKE '%,tb_treatment_completion_duration_unit,%'",
"SELECT 'm_synctabledetail does not exist - tb_treatment_completion_duration_unit sync registration skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql = IF(@sync_id IS NOT NULL,
"UPDATE db_iemr.m_synctabledetail
    SET VanColumnName    = CONCAT(VanColumnName, ',tb_treatment_completion_duration_unit'),
        ServerColumnName = CONCAT(ServerColumnName, ',tb_treatment_completion_duration_unit')
  WHERE SyncTableDetailID = @sync_id",
"SELECT 'tb_screening sync row missing or tb_treatment_completion_duration_unit already registered - skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
