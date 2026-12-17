USE db_iemr;

-- ==========================================================
-- V180: Inventory - t_itemstockentry.TotalCostPrice (total cost of the stock row; unit cost =
-- TotalCostPrice / Quantity). Written by stock entry, opening balance, local purchase and
-- receipts, and read by the stock reports and smart suggestions. Safe to re-run.
-- ==========================================================

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
                    AND TABLE_NAME = 't_itemstockentry' AND COLUMN_NAME = 'TotalCostPrice');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE t_itemstockentry ADD COLUMN TotalCostPrice DOUBLE NULL',
    'SELECT ''t_itemstockentry.TotalCostPrice already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
