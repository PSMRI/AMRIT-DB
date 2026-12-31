USE db_iemr;

-- ==========================================================
-- V185: incentive_activity_doc - proof documents of an incentive (FLW-API)
--  Images / files of the form an incentive came from (meeting photos, MDSR / CDR files,
--  kit photos, MCP card, ANC file, uploads from the incentive screen), one row per
--  document, kept with the incentive record and its beneficiary. Sent with the
--  payment request to the SSD portal and returned by the incentive APIs.
--  Entity: com.iemr.flw.domain.iemr.IncentiveActivityDoc
-- Safe to re-run: the table is created only when missing; columns added later in
-- development (activity_id, asha_id, ben_id, ben_name, source_table, created_date) are added only when missing.
-- ==========================================================

CREATE TABLE IF NOT EXISTS `incentive_activity_doc` (
  `id` BIGINT NOT NULL AUTO_INCREMENT,
  `incentive_record_id` BIGINT NOT NULL COMMENT 'incentive_activity_record.id',
  `activity_id` BIGINT NULL,
  `asha_id` INT NULL,
  `ben_id` BIGINT NULL,
  `ben_name` VARCHAR(255) NULL,
  `source_table` VARCHAR(100) NULL COMMENT 'form table the document was taken from, or upload',
  `doc` LONGTEXT NULL COMMENT 'Base64 image or file path as stored on the form',
  `created_date` DATETIME NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `IX_IncentiveActivityDoc_Record` (`incentive_record_id`),
  KEY `IX_IncentiveActivityDoc_Asha` (`asha_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET @schema_name = 'db_iemr';
SET @tbl_name = 'incentive_activity_doc';

SET @col_name = 'activity_id';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN activity_id BIGINT NULL'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'asha_id';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN asha_id INT NULL'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'ben_id';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ben_id BIGINT NULL'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'created_date';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN created_date DATETIME NULL DEFAULT CURRENT_TIMESTAMP'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'ben_name';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ben_name VARCHAR(255) NULL'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @col_name = 'source_table';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN source_table VARCHAR(100) NULL'),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = @schema_name
                   AND TABLE_NAME = @tbl_name AND INDEX_NAME = 'IX_IncentiveActivityDoc_Record');
SET @sql = IF(@idx_exists = 0, 'CREATE INDEX IX_IncentiveActivityDoc_Record ON incentive_activity_doc (incentive_record_id)',
              'SELECT ''IX_IncentiveActivityDoc_Record already exists''');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
