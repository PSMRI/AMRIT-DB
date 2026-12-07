USE db_iemr;

-- ==========================================================
-- V158: X-ray details on diagnostic documents, their camp -> central sync, and the retest action record
--
--   1. tb_diagnostic_document: adds body_part (VARCHAR(100) NULL) and clinical_notes (TEXT NULL), sent by
--      the camp uploader (MMU-API /clinicalDocument/upload).
--   2. tb_diagnostic_document: widens the unique key so one order can carry several images of the same
--      document type (e.g. Chest PA + LAT):
--        uk_diagnostic_document_external_order_id_doctype (external_order_id, document_type)
--        -> uk_diagnostic_document_ext_order_doctype_file (external_order_id, document_type, stored_file_name)
--      The device integration names its file after the order, so its re-polls still hit the key as
--      before; camp uploads use a UUID file name. stored_file_name is TEXT, hence the 150-char prefix.
--   3. m_synctabledetail: appends body_part and clinical_notes to the existing tb_diagnostic_document row
--      (ServerColumnName / VanColumnName) so they up-sync from camp to central, as V107 did for
--      docsProcessed. No new rows; only that row is updated.
--   4. t_clinical_assessment_retest_action (new): the camp's record of acting on a Clinical Specialist
--      retest. When a result is submitted for a retest's test (FLW-API /diagnostic/order/manualResult),
--      FLW-API records it here; the retest then leaves /diagnostic/retest/getRetestList and the STOP-TB
--      changes feed sends it to the tablet as a delete (type cxrAssessment).
--        RetestRequestID      retest ID on central (the camp copy's CentralID) = feed data.retestRequestId
--        CampRetestRequestID  the camp row's RetestRequestID at the time of the action
--      One row per retest and action (uk_retest_action); FLW-API inserts with INSERT IGNORE.
--      Camp-only record: never down-synced or up-synced.
--
-- Schema only; the new columns are NULLable, so existing inserts are unaffected.
-- Idempotent: every step checks information_schema first and does nothing when already applied.
-- Run on both central and camp db_iemr.
-- ==========================================================

-- 1a) body_part
SET @col = (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE()
  AND table_name = 'tb_diagnostic_document' AND column_name = 'body_part');
SET @sql = IF(@col = 0,
  'ALTER TABLE `tb_diagnostic_document` ADD COLUMN `body_part` VARCHAR(100) NULL COMMENT ''X-ray body part and view, e.g. Chest PA''',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 1b) clinical_notes
SET @col = (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE()
  AND table_name = 'tb_diagnostic_document' AND column_name = 'clinical_notes');
SET @sql = IF(@col = 0,
  'ALTER TABLE `tb_diagnostic_document` ADD COLUMN `clinical_notes` TEXT NULL COMMENT ''Clinical notes from the camp user''',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2) Widen the unique key (drop the old one if present, add the new one if missing)
SET @has_new = (SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema = DATABASE()
  AND table_name = 'tb_diagnostic_document' AND index_name = 'uk_diagnostic_document_ext_order_doctype_file');
SET @has_old = (SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema = DATABASE()
  AND table_name = 'tb_diagnostic_document' AND index_name = 'uk_diagnostic_document_external_order_id_doctype');
SET @sql = IF(@has_new > 0, 'SELECT 1',
  CONCAT('ALTER TABLE `tb_diagnostic_document` ',
         IF(@has_old > 0, 'DROP INDEX `uk_diagnostic_document_external_order_id_doctype`, ', ''),
         'ADD UNIQUE KEY `uk_diagnostic_document_ext_order_doctype_file` (`external_order_id`, `document_type`, `stored_file_name`(150))'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3) Sync body_part and clinical_notes from camp to central (only if the column exists and is not listed yet)
SET @old_safe_updates := @@SQL_SAFE_UPDATES;
SET sql_safe_updates = 0;

SET @tbl_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'm_synctabledetail'
);
SET @col_server_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'm_synctabledetail' AND COLUMN_NAME = 'ServerColumnName'
);
SET @col_van_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'm_synctabledetail' AND COLUMN_NAME = 'VanColumnName'
);

-- ------------------------------------------------------------
-- 3a) body_part
-- ------------------------------------------------------------
SET @doc_col_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'tb_diagnostic_document' AND COLUMN_NAME = 'body_part'
);
SET @sql := IF(@tbl_exists = 1 AND @col_server_exists = 1 AND @col_van_exists = 1 AND @doc_col_exists = 1,
"UPDATE m_synctabledetail
SET ServerColumnName = CASE
        WHEN FIND_IN_SET('body_part', ServerColumnName) = 0
        THEN CONCAT(ServerColumnName, ',body_part')
        ELSE ServerColumnName
    END,
    VanColumnName = CASE
        WHEN FIND_IN_SET('body_part', VanColumnName) = 0
        THEN CONCAT(VanColumnName, ',body_part')
        ELSE VanColumnName
    END
WHERE TableName = 'tb_diagnostic_document'
  AND (
      FIND_IN_SET('body_part', ServerColumnName) = 0
      OR FIND_IN_SET('body_part', VanColumnName) = 0
  )",
"SELECT 'SKIPPED: m_synctabledetail or tb_diagnostic_document.body_part not found - body_part sync update skipped' AS message");

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ------------------------------------------------------------
-- 3b) clinical_notes
-- ------------------------------------------------------------
SET @doc_col_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'tb_diagnostic_document' AND COLUMN_NAME = 'clinical_notes'
);
SET @sql := IF(@tbl_exists = 1 AND @col_server_exists = 1 AND @col_van_exists = 1 AND @doc_col_exists = 1,
"UPDATE m_synctabledetail
SET ServerColumnName = CASE
        WHEN FIND_IN_SET('clinical_notes', ServerColumnName) = 0
        THEN CONCAT(ServerColumnName, ',clinical_notes')
        ELSE ServerColumnName
    END,
    VanColumnName = CASE
        WHEN FIND_IN_SET('clinical_notes', VanColumnName) = 0
        THEN CONCAT(VanColumnName, ',clinical_notes')
        ELSE VanColumnName
    END
WHERE TableName = 'tb_diagnostic_document'
  AND (
      FIND_IN_SET('clinical_notes', ServerColumnName) = 0
      OR FIND_IN_SET('clinical_notes', VanColumnName) = 0
  )",
"SELECT 'SKIPPED: m_synctabledetail or tb_diagnostic_document.clinical_notes not found - clinical_notes sync update skipped' AS message");

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Cleanup
SET sql_safe_updates = @old_safe_updates;
SET @tbl_exists := NULL, @col_server_exists := NULL, @col_van_exists := NULL,
    @doc_col_exists := NULL, @sql := NULL, @old_safe_updates := NULL;

-- 4) t_clinical_assessment_retest_action
CREATE TABLE IF NOT EXISTS `t_clinical_assessment_retest_action` (
  `ActionID` BIGINT NOT NULL AUTO_INCREMENT,
  `RetestRequestID` BIGINT NOT NULL COMMENT 'retest ID on central (camp copy CentralID) = feed data.retestRequestId',
  `CampRetestRequestID` BIGINT NULL COMMENT 'camp row RetestRequestID at the time of the action',
  `BeneficiaryID` BIGINT NULL,
  `TestType` VARCHAR(10) NOT NULL COMMENT 'XRAY or NAAT',
  `Action` VARCHAR(20) NOT NULL COMMENT 'SUBMITTED',
  `ActedBy` VARCHAR(50) NULL,
  `ActedAt` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ActionID`),
  UNIQUE KEY `uk_retest_action` (`RetestRequestID`, `Action`),
  KEY `idx_retest_action_acted_at` (`ActedAt`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
