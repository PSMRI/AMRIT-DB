USE db_iemr;

-- ==========================================================
-- V174: STOP-681 (S5.2) assets in the opening balance at go-live.
-- Old assets have no supplier / invoice: SupplierID becomes optional and EntrySource marks
-- asset entries made from the opening balance (the opening number stands in for the invoice).
-- Safe to re-run.
-- ==========================================================

ALTER TABLE t_asset_entry MODIFY COLUMN SupplierID INT NULL;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
                    AND TABLE_NAME = 't_asset_entry' AND COLUMN_NAME = 'EntrySource');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE t_asset_entry ADD COLUMN EntrySource VARCHAR(20) NOT NULL DEFAULT ''INVOICE'' COMMENT ''INVOICE | OPENING_BALANCE''',
    'SELECT ''t_asset_entry.EntrySource already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
