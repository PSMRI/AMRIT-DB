USE db_iemr;

-- ==========================================================
-- V170: STOP-669 "All States" items: m_item.IsAllStates (one item row covers every state of its service line)
-- Safe to re-run.
-- ==========================================================

-- STOP-669: "All States" items (Serviceline = Inventory). One m_item row covers every state of
-- its service line; Item Master lists and indent pickers show it in all states.
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
                    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'm_item' AND COLUMN_NAME = 'IsAllStates');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE m_item ADD COLUMN IsAllStates TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''1 = item covers all states of its service line''',
    'SELECT ''m_item.IsAllStates already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;
