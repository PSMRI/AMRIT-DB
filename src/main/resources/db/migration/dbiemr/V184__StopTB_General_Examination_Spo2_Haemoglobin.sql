-- AMM-2802 (STOP-1035, STOP-1036): SpO2 and Haemoglobin on the nurse General Examination
-- (tb_stoptb_general_examination):
--   spo2:        %, whole number
--   haemoglobin: g/dL, one decimal place
-- and their registration for van <-> server sync in m_synctabledetail.
--
-- m_synctabledetail can hold more than one row for this table: one with SyncTableGroupID NULL and one in
-- group 11. The upload reads rows by group, so EVERY row is updated here; updating only
-- MIN(SyncTableDetailID), as V138 does, would change the unused row and the values would not reach central.
--
-- Idempotent: columns are added only if missing, and a sync list is changed only if it lacks the column.
USE db_iemr;

SET @schema_name = 'db_iemr';
SET @tbl_name = 'tb_stoptb_general_examination';

SET @col_name = 'spo2';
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
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' ', @col_def, ' AFTER random_blood_sugar'),
IF(@tbl_exists = 0,
CONCAT('SELECT ''', @tbl_name, ' does not exist'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists''')
)
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'haemoglobin';
SET @col_def = 'DECIMAL(4,1) NULL';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@tbl_exists > 0 AND @col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' ', @col_def, ' AFTER spo2'),
IF(@tbl_exists = 0,
CONCAT('SELECT ''', @tbl_name, ' does not exist'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists''')
)
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Register both columns for van <-> server sync, on every row of this table
SET @sync_tbl_exists = (SELECT COUNT(*) FROM information_schema.tables
                        WHERE table_schema = 'db_iemr' AND table_name = 'm_synctabledetail');
SET @old_safe_updates = @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;

SET @sql = IF(@sync_tbl_exists > 0,
"UPDATE db_iemr.m_synctabledetail
    SET VanColumnName    = CONCAT(VanColumnName, ',spo2'),
        ServerColumnName = CONCAT(ServerColumnName, ',spo2')
  WHERE TableName = 'tb_stoptb_general_examination'
    AND CONCAT(',', VanColumnName, ',') NOT LIKE '%,spo2,%'
    AND CONCAT(',', ServerColumnName, ',') NOT LIKE '%,spo2,%'",
"SELECT 'm_synctabledetail does not exist - spo2 sync registration skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql = IF(@sync_tbl_exists > 0,
"UPDATE db_iemr.m_synctabledetail
    SET VanColumnName    = CONCAT(VanColumnName, ',haemoglobin'),
        ServerColumnName = CONCAT(ServerColumnName, ',haemoglobin')
  WHERE TableName = 'tb_stoptb_general_examination'
    AND CONCAT(',', VanColumnName, ',') NOT LIKE '%,haemoglobin,%'
    AND CONCAT(',', ServerColumnName, ',') NOT LIKE '%,haemoglobin,%'",
"SELECT 'm_synctabledetail does not exist - haemoglobin sync registration skipped'");
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET SQL_SAFE_UPDATES = @old_safe_updates;
