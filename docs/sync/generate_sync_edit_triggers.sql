-- Generates the "edited after upload" triggers of dbiemr/V166, V167 and dbidentity/V44.
-- Not a migration; Flyway never runs it. See docs/sync/README.md for when and how to use it.
--
-- Run it against a database that has the full list of uploaded tables in db_iemr.m_synctabledetail
-- (a camp laptop or the central server) and paste the output into a NEW migration:
--
--   mysql -N -r --init-command="SET @target_schema='db_iemr'"     < docs/sync/generate_sync_edit_triggers.sql
--   mysql -N -r --init-command="SET @target_schema='db_identity'" < docs/sync/generate_sync_edit_triggers.sql
--
-- Run it again whenever a table is added to m_synctabledetail, and ship the new trigger in a new
-- migration (released migrations are never edited).
--
-- One trigger per uploaded, non-master table. CentralID, LastDownSyncDate and last_polled_at (the
-- vendor poller's own write, dbiemr/V167) are compared only where the table has them.

SELECT CONCAT(
  'DROP TRIGGER IF EXISTS `trg_sync_edit_', LOWER(t.TABLE_NAME), '`;\n',
  'CREATE TRIGGER `trg_sync_edit_', LOWER(t.TABLE_NAME), '` BEFORE UPDATE ON `', t.TABLE_NAME, '` FOR EACH ROW\n',
  '  SET NEW.Processed = IF(OLD.Processed = ''P'' AND NEW.Processed = ''P''',
  ' AND NEW.SyncedDate <=> OLD.SyncedDate AND NEW.VanSerialNo <=> OLD.VanSerialNo',
  IF(SUM(LOWER(c.COLUMN_NAME) = 'centralid') > 0, ' AND NEW.CentralID <=> OLD.CentralID', ''),
  IF(SUM(LOWER(c.COLUMN_NAME) = 'lastdownsyncdate') > 0, ' AND NEW.LastDownSyncDate <=> OLD.LastDownSyncDate', ''),
  IF(SUM(LOWER(c.COLUMN_NAME) = 'last_polled_at') > 0, ' AND NEW.last_polled_at <=> OLD.last_polled_at', ''),
  ' AND (SELECT SettingValue FROM db_iemr.t_sync_local_setting WHERE SettingName = ''van_edit_resync'') = ''1'', ''U'', NEW.Processed);\n')
FROM (SELECT DISTINCT LOWER(SchemaName) AS schema_name, LOWER(TableName) AS table_name
        FROM db_iemr.m_synctabledetail
       WHERE IFNULL(IsMaster, b'0') = b'0' AND IFNULL(Deleted, b'0') = b'0' AND TableName IS NOT NULL) s
JOIN information_schema.TABLES t
  ON LOWER(t.TABLE_SCHEMA) = s.schema_name AND LOWER(t.TABLE_NAME) = s.table_name AND t.TABLE_TYPE = 'BASE TABLE'
JOIN information_schema.COLUMNS c
  ON c.TABLE_SCHEMA = t.TABLE_SCHEMA AND c.TABLE_NAME = t.TABLE_NAME
WHERE s.schema_name = @target_schema
GROUP BY t.TABLE_SCHEMA, t.TABLE_NAME
HAVING SUM(LOWER(c.COLUMN_NAME) = 'processed') > 0
   AND SUM(LOWER(c.COLUMN_NAME) = 'synceddate') > 0
   AND SUM(LOWER(c.COLUMN_NAME) = 'vanserialno') > 0
ORDER BY LOWER(t.TABLE_NAME);
