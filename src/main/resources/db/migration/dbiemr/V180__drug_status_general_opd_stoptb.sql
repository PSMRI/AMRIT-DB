USE db_iemr;

SET @schema_name = 'db_iemr';
SET @tbl_name = 'tb_stoptb_general_opd';

SET @col_name = 'drugStatus';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
SET @schema_name = 'db_iemr';
SET @tbl_name = 'tb_stoptb_general_opd';

SET @col_name = 'drugStatus';
SET @col_exists = 0;

PREPARE chk_col FROM '
SELECT COUNT(*) INTO @col_exists
FROM information_schema.columns
WHERE table_schema = ?
AND table_name = ?
AND column_name = ?
';

EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;

SET @sql = IF(
    @col_exists = 0,
    CONCAT(
        'ALTER TABLE ', @schema_name, '.', @tbl_name,
        ' ADD COLUMN ', @col_name, ' VARCHAR(100) NULL'
    ),
    CONCAT(
        'SELECT ''', @col_name, ' column already exists'''
    )
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;