
USE db_iemr;

SET @schema_name = 'db_iemr';
SET @tbl_name = 'm_user';

-- Create temporary table for migration columns
DROP TEMPORARY TABLE IF EXISTS temp_migration_columns;

CREATE TEMPORARY TABLE temp_migration_columns (
    col_name VARCHAR(100),
    col_def VARCHAR(250)
);

-- All gamification fields as BOOLEAN
INSERT INTO temp_migration_columns (col_name, col_def) VALUES
('gamificationEnabled', 'BOOLEAN NULL DEFAULT FALSE'),
('badgesMechanics', 'BOOLEAN NULL DEFAULT FALSE'),
('monthlyRecapMechanics', 'BOOLEAN NULL DEFAULT FALSE'),
('eveningNotifications', 'BOOLEAN NULL DEFAULT FALSE'),
('consistencyDashboard', 'BOOLEAN NULL DEFAULT FALSE');

DELIMITER $$

DROP PROCEDURE IF EXISTS add_gamification_columns$$

CREATE PROCEDURE add_gamification_columns()
BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_col_name VARCHAR(100);
    DECLARE v_col_def VARCHAR(250);
    DECLARE v_col_exists INT DEFAULT 0;
    DECLARE v_tbl_exists INT DEFAULT 0;

    DECLARE col_cursor CURSOR FOR
        SELECT col_name, col_def
        FROM temp_migration_columns;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    -- Check table existence
    SELECT COUNT(*) INTO v_tbl_exists
    FROM information_schema.tables
    WHERE table_schema = DATABASE()
      AND table_name = 'm_user';

    IF v_tbl_exists = 0 THEN

        SELECT 'm_user table does not exist' AS migration_status;

    ELSE

        OPEN col_cursor;

        read_loop: LOOP

            FETCH col_cursor INTO v_col_name, v_col_def;

            IF done = 1 THEN
                LEAVE read_loop;
            END IF;

            -- Check column existence
            SELECT COUNT(*) INTO v_col_exists
            FROM information_schema.columns
            WHERE table_schema = DATABASE()
              AND table_name = 'm_user'
              AND column_name = v_col_name;

            IF v_col_exists = 0 THEN

                SET @sql = CONCAT(
                    'ALTER TABLE `m_user` ADD COLUMN `',
                    v_col_name, '` ', v_col_def
                );

                PREPARE stmt FROM @sql;
                EXECUTE stmt;
                DEALLOCATE PREPARE stmt;

                SELECT CONCAT(
                    v_col_name, ' added successfully'
                ) AS migration_status;

            ELSE

                SELECT CONCAT(
                    v_col_name, ' already exists - skipped'
                ) AS migration_status;

            END IF;

        END LOOP;

        CLOSE col_cursor;

    END IF;

END$$

CALL add_gamification_columns()$$

DROP PROCEDURE IF EXISTS add_gamification_columns$$

DELIMITER ;

DROP TEMPORARY TABLE IF EXISTS temp_migration_columns;


-- Badge Configuration
CREATE TABLE IF NOT EXISTS `badge_config` (
    `config_key` VARCHAR(100) NOT NULL,
    `config_value` VARCHAR(500) NOT NULL,
    PRIMARY KEY (`config_key`)
);


-- Badge Earned
CREATE TABLE IF NOT EXISTS `badge_earned` (
    `id` BIGINT NOT NULL AUTO_INCREMENT,
    `user_id` INT NOT NULL,
    `badge_id` VARCHAR(50) NOT NULL,
    `level` INT NOT NULL,
    `award_key` VARCHAR(64) NOT NULL DEFAULT '',
    `earned_at` BIGINT NOT NULL,
    `received_at` BIGINT NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_badge_earned_user_badge_level_key`
        (`user_id`, `badge_id`, `level`, `award_key`)
);


-- Badge Streak Freeze
CREATE TABLE IF NOT EXISTS `badge_streak_freeze` (
    `id` BIGINT NOT NULL AUTO_INCREMENT,
    `user_id` INT DEFAULT NULL,
    `badge_id` VARCHAR(50) DEFAULT NULL,
    `start_date` BIGINT NOT NULL,
    `end_date` BIGINT NOT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_badge_streak_freeze_user_badge` (`user_id`, `badge_id`),
    KEY `idx_badge_streak_freeze_dates` (`start_date`, `end_date`)
);
