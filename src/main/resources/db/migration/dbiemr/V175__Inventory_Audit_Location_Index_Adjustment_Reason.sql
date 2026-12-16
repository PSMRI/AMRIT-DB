USE db_iemr;

-- ==========================================================
-- V175: brings db_iemr in line with Admin-API's own scripts
--  1. t_inventory_audit index on location (audit log filtered by state / district / store),
--     as in Admin-API db/inventory_audit_location.sql
--  2. t_stock_adjustment.Reason as TEXT, as in Admin-API db/stock_adjustment.sql (the API does
--     not limit the reason's length; V169 created it as VARCHAR(500))
-- Safe to re-run.
-- ==========================================================

SET @c := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
           AND TABLE_NAME = 't_inventory_audit' AND INDEX_NAME = 'IX_InventoryAudit_Location');
SET @ddl := IF(@c = 0, 'CREATE INDEX IX_InventoryAudit_Location ON t_inventory_audit (StateID, DistrictID, FacilityID)',
               'SELECT ''IX_InventoryAudit_Location already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

ALTER TABLE t_stock_adjustment MODIFY COLUMN Reason TEXT NOT NULL;
