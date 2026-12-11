SET @has_table = (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'db_iemr' AND table_name = 'm_nikshay_village');
SET @has_col = (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = 'db_iemr' AND table_name = 'm_nikshay_village' AND column_name = 'PinCode');
SET @sql = IF(@has_table = 1 AND @has_col = 0, 'ALTER TABLE db_iemr.m_nikshay_village ADD COLUMN PinCode VARCHAR(10) NULL', 'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
