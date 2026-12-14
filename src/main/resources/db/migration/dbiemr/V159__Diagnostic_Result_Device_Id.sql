USE db_iemr;

-- ==========================================================
-- V159: device ID on diagnostic results, its camp -> central sync, and its tablet change feed
--
--   1. tb_diagnostic_result: adds device_id (VARCHAR(100) NULL), the device that produced the test's
--      result, written by FLW-API for every result type:
--        XRAY_CHEST     the camp's X-ray device ID (FLW-API env diagnostic.xray.device-id)
--        MTB / MTB_PLUS the TrueNat's TruelabId from the vendor result (rawJson.TruelabId)
--        MDR_RIF        the same, from the RIF component of the vendor result
--      When a vendor result matches a manually entered one, FLW-API updates only this column.
--   2. m_synctabledetail: appends device_id to the existing tb_diagnostic_result row
--      (ServerColumnName / VanColumnName) so it up-syncs from camp to central, as V146 did for
--      result_type. No new rows; only that row is updated.
--   3. trg_scl_tb_diagnostic_result_au (V135): also fires when only device_id changes, so the
--      STOP-TB changes feed re-sends the order (its results carry deviceId) to the tablet. The
--      trigger is otherwise unchanged.
--
-- Schema only; the new column is NULLable, so existing inserts are unaffected.
-- Idempotent: steps 1 and 2 check information_schema first and do nothing when already applied;
-- step 3 drops and recreates the trigger.
-- Run on both central and camp db_iemr.
-- ==========================================================

-- 1) device_id
SET @col = (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE()
  AND table_name = 'tb_diagnostic_result' AND column_name = 'device_id');
SET @sql = IF(@col = 0,
  'ALTER TABLE `tb_diagnostic_result` ADD COLUMN `device_id` VARCHAR(100) NULL COMMENT ''Device that produced the result: X-ray device ID (env) or TrueNat TruelabId'' AFTER `drug_resistance_presence`',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2) Sync device_id from camp to central (only if the column exists and is not listed yet)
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
SET @result_col_exists := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'tb_diagnostic_result' AND COLUMN_NAME = 'device_id'
);
SET @sql := IF(@tbl_exists = 1 AND @col_server_exists = 1 AND @col_van_exists = 1 AND @result_col_exists = 1,
"UPDATE m_synctabledetail
SET ServerColumnName = CASE
        WHEN FIND_IN_SET('device_id', ServerColumnName) = 0
        THEN CONCAT(ServerColumnName, ',device_id')
        ELSE ServerColumnName
    END,
    VanColumnName = CASE
        WHEN FIND_IN_SET('device_id', VanColumnName) = 0
        THEN CONCAT(VanColumnName, ',device_id')
        ELSE VanColumnName
    END
WHERE TableName = 'tb_diagnostic_result'
  AND (
      FIND_IN_SET('device_id', ServerColumnName) = 0
      OR FIND_IN_SET('device_id', VanColumnName) = 0
  )",
"SELECT 'SKIPPED: m_synctabledetail or tb_diagnostic_result.device_id not found - device_id sync update skipped' AS message");

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Cleanup
SET sql_safe_updates = @old_safe_updates;
SET @col := NULL, @tbl_exists := NULL, @col_server_exists := NULL, @col_van_exists := NULL,
    @result_col_exists := NULL, @sql := NULL, @old_safe_updates := NULL;

-- 3) Change feed: a device_id-only change re-sends the order (V135 trigger plus device_id)
DROP TRIGGER IF EXISTS `trg_scl_tb_diagnostic_result_au`;
CREATE TRIGGER `trg_scl_tb_diagnostic_result_au` AFTER UPDATE ON `tb_diagnostic_result` FOR EACH ROW
  INSERT INTO db_iemr.t_sync_change_log (entity, row_pk, op, ben_reg_id, beneficiary_id)
  SELECT 'diagnostic_order', o.id, 'U', NULL, o.beneficiary_id FROM db_iemr.tb_diagnostic_order o
  WHERE o.external_order_id = NEW.external_order_id
    AND (NOT (NEW.provider_status <=> OLD.provider_status) OR NOT (NEW.result_summary <=> OLD.result_summary)
         OR NOT (NEW.tb_presence <=> OLD.tb_presence) OR NOT (NEW.tb_confidence <=> OLD.tb_confidence)
         OR NOT (NEW.drug_resistance_presence <=> OLD.drug_resistance_presence) OR NOT (NEW.deleted <=> OLD.deleted)
         OR NOT (NEW.external_order_id <=> OLD.external_order_id) OR NOT (NEW.device_id <=> OLD.device_id));
