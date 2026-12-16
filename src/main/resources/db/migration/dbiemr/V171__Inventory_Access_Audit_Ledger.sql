USE db_iemr;

-- ==========================================================
-- V169: STOP-TB Inventory E9 - access, audit trail and stock ledger (STOP-694 .. STOP-697)
--  1. t_inventory_audit: user, service line, location and the file of a bulk upload (S9.3)
--  2. t_stock_adjustment: damage / expiry / loss taken out of a store (S9.4, OQ-13)
--  3. Append-only rules: t_stock_ledger and t_inventory_audit rows can never be changed or
--     deleted; stock transaction rows can never be deleted (corrections are reversal entries)
-- Safe to re-run: columns and indexes are added only when missing; triggers are re-created.
-- ==========================================================

-- 1. Audit trail columns
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'UserID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN UserID INT NULL COMMENT ''m_user.UserID of the actor''',
               'SELECT ''t_inventory_audit.UserID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'ProviderServiceMapID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN ProviderServiceMapID INT NULL',
               'SELECT ''t_inventory_audit.ProviderServiceMapID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'StateID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN StateID INT NULL',
               'SELECT ''t_inventory_audit.StateID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'DistrictID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN DistrictID INT NULL',
               'SELECT ''t_inventory_audit.DistrictID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'BlockID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN BlockID INT NULL',
               'SELECT ''t_inventory_audit.BlockID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'FacilityID');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN FacilityID INT NULL COMMENT ''store the action was for''',
               'SELECT ''t_inventory_audit.FacilityID already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'Source');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN Source VARCHAR(255) NULL COMMENT ''inventory, or the API call that changed a master''',
               'SELECT ''t_inventory_audit.Source already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'FileName');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN FileName VARCHAR(255) NULL',
               'SELECT ''t_inventory_audit.FileName already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND COLUMN_NAME = 'FileContent');
SET @ddl := IF(@c = 0, 'ALTER TABLE t_inventory_audit ADD COLUMN FileContent LONGBLOB NULL COMMENT ''file of a bulk upload''',
               'SELECT ''t_inventory_audit.FileContent already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND INDEX_NAME = 'IX_InventoryAudit_Date');
SET @ddl := IF(@c = 0, 'CREATE INDEX IX_InventoryAudit_Date ON t_inventory_audit (CreatedDate)', 'SELECT ''IX_InventoryAudit_Date already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @c := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND INDEX_NAME = 'IX_InventoryAudit_State_Date');
SET @ddl := IF(@c = 0, 'CREATE INDEX IX_InventoryAudit_State_Date ON t_inventory_audit (StateID, CreatedDate)', 'SELECT ''IX_InventoryAudit_State_Date already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. Stock adjustment
CREATE TABLE IF NOT EXISTS t_stock_adjustment (
    AdjustmentID    INT AUTO_INCREMENT PRIMARY KEY,
    AdjustmentNo    VARCHAR(50)    NOT NULL,
    FacilityID      INT            NOT NULL,
    ItemID          INT            NOT NULL,
    BatchNo         VARCHAR(100)   NULL,
    ExpiryDate      DATE           NULL,
    AdjustmentType  VARCHAR(20)    NOT NULL,   -- DAMAGE, EXPIRY, LOSS
    Quantity        INT            NOT NULL,
    Reason          VARCHAR(500)   NOT NULL,
    CreatedBy       VARCHAR(100)   NOT NULL,
    CreatedDate     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY UX_StockAdjustment_No (AdjustmentNo),
    KEY IX_StockAdjustment_Store (FacilityID, CreatedDate)
);

SET @c := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_stock_ledger' AND INDEX_NAME = 'IX_StockLedger_Store_Date');
SET @ddl := IF(@c = 0, 'CREATE INDEX IX_StockLedger_Store_Date ON t_stock_ledger (FacilityID, CreatedDate)', 'SELECT ''IX_StockLedger_Store_Date already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3. Append-only rules
DROP TRIGGER IF EXISTS `trg_stock_ledger_no_update`;
CREATE TRIGGER `trg_stock_ledger_no_update` BEFORE UPDATE ON `t_stock_ledger` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock ledger entries cannot be changed. Post a reversal entry.';

DROP TRIGGER IF EXISTS `trg_stock_ledger_no_delete`;
CREATE TRIGGER `trg_stock_ledger_no_delete` BEFORE DELETE ON `t_stock_ledger` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock ledger entries cannot be deleted. Post a reversal entry.';

DROP TRIGGER IF EXISTS `trg_inventory_audit_no_update`;
CREATE TRIGGER `trg_inventory_audit_no_update` BEFORE UPDATE ON `t_inventory_audit` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The audit log is read-only.';

DROP TRIGGER IF EXISTS `trg_inventory_audit_no_delete`;
CREATE TRIGGER `trg_inventory_audit_no_delete` BEFORE DELETE ON `t_inventory_audit` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The audit log is read-only.';

DROP TRIGGER IF EXISTS `trg_stock_adjustment_no_update`;
CREATE TRIGGER `trg_stock_adjustment_no_update` BEFORE UPDATE ON `t_stock_adjustment` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock adjustments cannot be changed. Reverse the ledger entry.';

DROP TRIGGER IF EXISTS `trg_inv_movement_no_delete`;
CREATE TRIGGER `trg_inv_movement_no_delete` BEFORE DELETE ON `t_inventory_movement` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_inv_movement_line_no_delete`;
CREATE TRIGGER `trg_inv_movement_line_no_delete` BEFORE DELETE ON `t_inventory_movement_line` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_stock_invoice_no_delete`;
CREATE TRIGGER `trg_stock_invoice_no_delete` BEFORE DELETE ON `t_stock_invoice` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_stock_invoice_line_no_delete`;
CREATE TRIGGER `trg_stock_invoice_line_no_delete` BEFORE DELETE ON `t_stock_invoice_line` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_local_purchase_no_delete`;
CREATE TRIGGER `trg_local_purchase_no_delete` BEFORE DELETE ON `t_local_purchase` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_local_purchase_line_no_delete`;
CREATE TRIGGER `trg_local_purchase_line_no_delete` BEFORE DELETE ON `t_local_purchase_line` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_camp_issue_no_delete`;
CREATE TRIGGER `trg_camp_issue_no_delete` BEFORE DELETE ON `t_camp_issue` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_camp_issue_line_no_delete`;
CREATE TRIGGER `trg_camp_issue_line_no_delete` BEFORE DELETE ON `t_camp_issue_line` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

DROP TRIGGER IF EXISTS `trg_stock_adjustment_no_delete`;
CREATE TRIGGER `trg_stock_adjustment_no_delete` BEFORE DELETE ON `t_stock_adjustment` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock transactions cannot be deleted. Post a reversal or cancel entry.';

-- ROLLBACK (manual only): DROP TRIGGER IF EXISTS <each trigger above>; the columns and
-- t_stock_adjustment can stay.
