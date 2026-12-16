USE db_iemr;

SET @schema_name = 'db_iemr';
SET @tbl_name = 't_clinical_assessment';

-- 1. Specialisation, after DoctorName
SET @col_name = 'Specialisation';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' VARCHAR(100) NULL COMMENT ''copied from m_user.Specialisation at submit'' AFTER DoctorName'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. Drop SpecialistType
SET @col_name = 'SpecialistType';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 1,
CONCAT('ALTER TABLE ', @tbl_name, ' DROP COLUMN ', @col_name),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already dropped'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
