USE db_identity;

-- Consent Manager (DPDPA): offline sync of the consent tables (Consent-API feature 011,
-- specs/011-consent-offline-sync). Consent data uses the existing AMRIT van sync of MMU-API: the van-to-server
-- upload (db_iemr.m_synctabledetail) and the download masters (db_iemr.m_downloadmastertable).
-- Same pattern as V38: each table is altered only if its new columns are not there yet, and each registration row
-- is inserted only if it is missing, so the script can be run again safely. Nothing is dropped or renamed, and no
-- personal data is added. The cm_audit_log hash does not use any of these columns.
-- Needs V38 (common columns). Part 0 adds the cm_consent withdrawal columns of the consent-withdrawal V39 when they
-- are missing (same definitions): version 39 is also used by another migration on some databases, where that V39
-- never runs, and the cm_consent upload list includes both columns.
-- dbiemr migrations run before dbidentity, so the db_iemr sync tables exist here (same cross-schema write as V32).
--
-- 0. cm_consent gets withdrawal_reason and withdrawal_remarks if they are missing (as the consent-withdrawal V39).
-- 1. All 14 cm_ tables get the remaining sync columns (same names and types as the i_ tables, V12, V26, V27):
--    SyncFailureReason, ReservedForChange, DownSynced, DownSyncDate, DownSyncFailureReason, LastDownSyncDate,
--    CentralID, and the van-sync indexes ix_<table>_vansync, ix_<table>_vanid, ix_<table>_downsync.
-- 2. The text-key tables (cm_consent, cm_consent_evidence, cm_access_grant) get a numeric VanSerialNo filled by the
--    database: the van sync marks rows and central matches them on (VanSerialNo, VanID), both numeric.
-- 3. cm_consent_evidence gets FilePushed, FilePushedDate, FilePushFailureReason: the encrypted file is not in the
--    database, so the van pushes it to central after its row is synced (Consent-API).
-- 4. Upload registration: group "Consent" and one m_synctabledetail row per uploaded table.
-- 5. Download masters registration: purposes, notices, translations, notice purposes and the project consent
--    configuration (central-authored content the van needs offline).

SET @dbname = 'db_identity';

-- 0. Withdrawal columns on cm_consent (no-op where the consent-withdrawal V39 ran)
SET @tablename = 'cm_consent';
SET @columnname = 'withdrawal_reason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN ', @columnname, ' VARCHAR(50) NULL')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @columnname = 'withdrawal_remarks';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN ', @columnname, ' TEXT NULL')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 1. Sync columns and indexes on all cm_ tables

-- cm_purpose
SET @tablename = 'cm_purpose';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_purpose_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_purpose_vanid (VanID), ADD INDEX ix_cm_purpose_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice
SET @tablename = 'cm_notice';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_notice_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_notice_vanid (VanID), ADD INDEX ix_cm_notice_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_translation
SET @tablename = 'cm_notice_translation';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_notice_translation_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_notice_translation_vanid (VanID), ADD INDEX ix_cm_notice_translation_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_purpose
SET @tablename = 'cm_notice_purpose';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_notice_purpose_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_notice_purpose_vanid (VanID), ADD INDEX ix_cm_notice_purpose_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent
SET @tablename = 'cm_consent';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_consent_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_consent_vanid (VanID), ADD INDEX ix_cm_consent_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_purpose
SET @tablename = 'cm_consent_purpose';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_consent_purpose_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_consent_purpose_vanid (VanID), ADD INDEX ix_cm_consent_purpose_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_evidence
SET @tablename = 'cm_consent_evidence';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_consent_evidence_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_consent_evidence_vanid (VanID), ADD INDEX ix_cm_consent_evidence_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_guardian_link
SET @tablename = 'cm_guardian_link';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_guardian_link_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_guardian_link_vanid (VanID), ADD INDEX ix_cm_guardian_link_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_audit_log
SET @tablename = 'cm_audit_log';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_audit_log_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_audit_log_vanid (VanID), ADD INDEX ix_cm_audit_log_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_access_grant
SET @tablename = 'cm_access_grant';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_access_grant_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_access_grant_vanid (VanID), ADD INDEX ix_cm_access_grant_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_notification
SET @tablename = 'cm_consent_notification';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_consent_notification_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_consent_notification_vanid (VanID), ADD INDEX ix_cm_consent_notification_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_request
SET @tablename = 'cm_notice_request';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_notice_request_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_notice_request_vanid (VanID), ADD INDEX ix_cm_notice_request_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_legacy_batch
SET @tablename = 'cm_legacy_batch';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_legacy_batch_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_legacy_batch_vanid (VanID), ADD INDEX ix_cm_legacy_batch_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_legacy_row
SET @tablename = 'cm_legacy_row';
SET @columnname = 'SyncFailureReason';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL, ADD COLUMN DownSynced CHAR(1) NOT NULL DEFAULT ''N'' COMMENT ''N never sent / P delivered / U update pending / F conflict'', ADD COLUMN DownSyncDate DATETIME NULL, ADD COLUMN DownSyncFailureReason VARCHAR(255) NULL, ADD COLUMN LastDownSyncDate DATETIME NULL, ADD COLUMN CentralID BIGINT NULL COMMENT ''primary key of this row in the central DB'', ADD INDEX ix_cm_legacy_row_vansync (VanSerialNo, VanID), ADD INDEX ix_cm_legacy_row_vanid (VanID), ADD INDEX ix_cm_legacy_row_downsync (VanID, DownSynced)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. Numeric VanSerialNo on the text-key tables. Rows without one are numbered after the highest existing number,
-- oldest first (LastModDate is kept), then the column becomes NOT NULL AUTO_INCREMENT (keyed by ix_<table>_vansync).
-- Central keeps the numbers vans send; its own rows get numbers too but have VanID NULL, so they never match a van
-- row (central matches on VanSerialNo AND VanID).

-- cm_consent
SET @cm_base = (SELECT COALESCE(MAX(VanSerialNo), 0) FROM db_identity.cm_consent);
UPDATE db_identity.cm_consent t
  JOIN (SELECT consent_id, ROW_NUMBER() OVER (ORDER BY CreatedDate, consent_id) AS rn
          FROM db_identity.cm_consent WHERE VanSerialNo IS NULL) n ON n.consent_id = t.consent_id
   SET t.VanSerialNo = @cm_base + n.rn, t.LastModDate = t.LastModDate;

SET @tablename = 'cm_consent';
SET @columnname = 'VanSerialNo';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname AND EXTRA LIKE '%auto_increment%') > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' MODIFY COLUMN VanSerialNo BIGINT NOT NULL AUTO_INCREMENT')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_evidence
SET @cm_base = (SELECT COALESCE(MAX(VanSerialNo), 0) FROM db_identity.cm_consent_evidence);
UPDATE db_identity.cm_consent_evidence t
  JOIN (SELECT evidence_id, ROW_NUMBER() OVER (ORDER BY CreatedDate, evidence_id) AS rn
          FROM db_identity.cm_consent_evidence WHERE VanSerialNo IS NULL) n ON n.evidence_id = t.evidence_id
   SET t.VanSerialNo = @cm_base + n.rn, t.LastModDate = t.LastModDate;

SET @tablename = 'cm_consent_evidence';
SET @columnname = 'VanSerialNo';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname AND EXTRA LIKE '%auto_increment%') > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' MODIFY COLUMN VanSerialNo BIGINT NOT NULL AUTO_INCREMENT')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_access_grant
SET @cm_base = (SELECT COALESCE(MAX(VanSerialNo), 0) FROM db_identity.cm_access_grant);
UPDATE db_identity.cm_access_grant t
  JOIN (SELECT grant_id, ROW_NUMBER() OVER (ORDER BY CreatedDate, grant_id) AS rn
          FROM db_identity.cm_access_grant WHERE VanSerialNo IS NULL) n ON n.grant_id = t.grant_id
   SET t.VanSerialNo = @cm_base + n.rn, t.LastModDate = t.LastModDate;

SET @tablename = 'cm_access_grant';
SET @columnname = 'VanSerialNo';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname AND EXTRA LIKE '%auto_increment%') > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' MODIFY COLUMN VanSerialNo BIGINT NOT NULL AUTO_INCREMENT')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. Evidence file push state (van side; central sets file_ref when the file arrives)
SET @tablename = 'cm_consent_evidence';
SET @columnname = 'FilePushed';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN FilePushed BIT(1) NOT NULL DEFAULT b''0'', ADD COLUMN FilePushedDate DATETIME NULL, ADD COLUMN FilePushFailureReason VARCHAR(255) NULL, ADD INDEX ix_cm_consent_evidence_push (Processed, FilePushed)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. Upload registration (van -> central)
--
-- Column lists:
--   * left out everywhere: the generated column cm_consent_purpose.current_key, the columns the sync manages on each
--     side (SyncFailureReason, DownSynced, DownSyncDate, DownSyncFailureReason, LastDownSyncDate, CentralID) and the
--     evidence file columns (file_ref is the van's own path; FilePushed*);
--   * datetimes are sent as date_format(col,'%Y-%m-%d %H:%i:%s.%f') so milliseconds survive (the audit hash covers
--     created_at); central reads the bare column name back;
--   * numeric-key tables: VanAutoIncColumnName is the own key; the van list sends it, the server list leaves it out
--     (central gives its own) and has VanSerialNo, which central fills from the own key;
--   * text-key tables: VanAutoIncColumnName is VanSerialNo; both lists send the text key, which central keeps, so the
--     consent_id links of the child rows stay valid.
-- Rows are inserted parent before child (the order inside the group).

INSERT INTO db_iemr.m_synctablegroup (SyncTableGroupName, SyncTableGroupDesc, Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'Consent', 'Consent manager (DPDPA): consents, decisions, guardians, proofs, SMS, access grants, audit log',
       b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctablegroup WHERE SyncTableGroupName = 'Consent');

SET @cm_group = (SELECT MIN(SyncTableGroupID) FROM db_iemr.m_synctablegroup WHERE SyncTableGroupName = 'Consent');

-- cm_consent
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_consent',
  'consent_id,beneficiary_reg_id,event_type,consenting_party,notice_version_id,language_code,text_hash,channel,mode,captured_by,provider_service_map_id,facility_id,service_point_id,service_line,device_id,call_id,captured_at,server_received_at,capture_time_flagged,sync_status,project_id,config_version,request_key,request_hash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,withdrawal_reason,withdrawal_remarks,ReservedForChange',
  'consent_id,beneficiary_reg_id,event_type,consenting_party,notice_version_id,language_code,text_hash,channel,mode,captured_by,provider_service_map_id,facility_id,service_point_id,service_line,device_id,call_id,date_format(captured_at,''%Y-%m-%d %H:%i:%s.%f''),date_format(server_received_at,''%Y-%m-%d %H:%i:%s.%f''),capture_time_flagged,sync_status,project_id,config_version,request_key,request_hash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,withdrawal_reason,withdrawal_remarks,ReservedForChange',
  'VanSerialNo', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent');

-- cm_consent_purpose
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_consent_purpose',
  'consent_id,beneficiary_reg_id,purpose_code,decision,status,version_no,is_current,valid_until,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ReservedForChange',
  'consent_purpose_id,consent_id,beneficiary_reg_id,purpose_code,decision,status,version_no,is_current,date_format(valid_until,''%Y-%m-%d %H:%i:%s.%f''),Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ReservedForChange',
  'consent_purpose_id', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_purpose');

-- cm_guardian_link
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_guardian_link',
  'consent_id,beneficiary_reg_id,guardian_type,guardian_name,guardian_phone,relationship,verification_method,verified_at,follow_up_required,valid_until,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
  'guardian_link_id,consent_id,beneficiary_reg_id,guardian_type,guardian_name,guardian_phone,relationship,verification_method,date_format(verified_at,''%Y-%m-%d %H:%i:%s.%f''),follow_up_required,date_format(valid_until,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
  'guardian_link_id', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_guardian_link');

-- cm_consent_evidence
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_consent_evidence',
  'evidence_id,consent_id,type,sha256,content_type,size_bytes,duration_sec,witness_name,witness_relationship,otp_status,masked_phone,call_id,uploaded_by,request_key,request_hash,created_at,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,declaration_text,declaration_wording,declaration_app_default,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
  'evidence_id,consent_id,type,sha256,content_type,size_bytes,duration_sec,witness_name,witness_relationship,otp_status,masked_phone,call_id,uploaded_by,request_key,request_hash,date_format(created_at,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,declaration_text,declaration_wording,declaration_app_default,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
  'VanSerialNo', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_evidence');

-- cm_consent_notification
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_consent_notification',
  'consent_id,channel,phone,status,attempted_at,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
  'notification_id,consent_id,channel,phone,status,date_format(attempted_at,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
  'notification_id', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_notification');

-- cm_access_grant
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_access_grant',
  'grant_id,beneficiary_reg_id,grant_type,grantee_user_id,grantee_name,grantee_facility_id,purposes,reason,days,status,valid_until,approved_at,approved_by,approval_masked_phone,revoked_at,reviewed_by,revoke_reason,requested_by,request_key,request_hash,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
  'grant_id,beneficiary_reg_id,grant_type,grantee_user_id,grantee_name,grantee_facility_id,purposes,reason,days,status,date_format(valid_until,''%Y-%m-%d %H:%i:%s.%f''),date_format(approved_at,''%Y-%m-%d %H:%i:%s.%f''),approved_by,approval_masked_phone,date_format(revoked_at,''%Y-%m-%d %H:%i:%s.%f''),reviewed_by,revoke_reason,requested_by,request_key,request_hash,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
  'VanSerialNo', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_access_grant');

-- cm_audit_log
INSERT INTO db_iemr.m_synctabledetail
  (SchemaName, TableName, ServerColumnName, VanColumnName, VanAutoIncColumnName, IsMaster, SyncTableGroupID,
   Deleted, Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_audit_log',
  'action,consent_id,beneficiary_reg_id,purpose,status,initiator,source_ip,created_at,prev_hash,entry_hash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ReservedForChange',
  'id,action,consent_id,beneficiary_reg_id,purpose,status,initiator,source_ip,date_format(created_at,''%Y-%m-%d %H:%i:%s.%f''),prev_hash,entry_hash,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ReservedForChange',
  'id', b'0', @cm_group, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_synctabledetail WHERE SchemaName = 'db_identity' AND TableName = 'cm_audit_log');

-- 5. Download masters registration (central -> van): the consent content the van needs offline, in the existing
-- "download masters" list (db_iemr.m_downloadmastertable), MasterType 'A' (every row; later downloads only rows
-- with LastModDate on or after the last download). The van upserts by primary key, which comes first in each list,
-- so central's IDs are kept. Datetimes are selected as text (date_format) so the van can insert them; the van list
-- has the plain column names in the same order. Sync columns are left out. Parents come before children
-- (cm_notice_translation and cm_notice_purpose point to cm_notice).

-- db_identity.cm_purpose
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_purpose',
  'purpose_id,purpose_code,version,name,description,legal_basis,is_mandatory,is_withdrawable,validity_days,is_active,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
  'purpose_id,purpose_code,version,name,description,legal_basis,is_mandatory,is_withdrawable,validity_days,is_active,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
  'purpose_id', 'A', NULL, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_purpose');

-- db_identity.cm_notice
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_notice',
  'notice_version_id,notice_code,version_no,context,is_material,status,approved_by,date_format(published_at,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,project_id,grievance_officer_name,grievance_phone,grievance_email,grievance_address,grievance_office_hours',
  'notice_version_id,notice_code,version_no,context,is_material,status,approved_by,published_at,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,project_id,grievance_officer_name,grievance_phone,grievance_email,grievance_address,grievance_office_hours',
  'notice_version_id', 'A', NULL, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice');

-- db_identity.cm_notice_translation
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_notice_translation',
  'translation_id,notice_version_id,language_code,language_name,body,data_items,retention,recipients,withdrawal_info,grievance_info,text_hash,audio_ref,helpline_script,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,declaration,representative_declaration,machine_translated,source_version',
  'translation_id,notice_version_id,language_code,language_name,body,data_items,retention,recipients,withdrawal_info,grievance_info,text_hash,audio_ref,helpline_script,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,declaration,representative_declaration,machine_translated,source_version',
  'translation_id', 'A', NULL, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice_translation');

-- db_identity.cm_notice_purpose
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_notice_purpose',
  'notice_version_id,purpose_code,display_rank,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
  'notice_version_id,purpose_code,display_rank,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
  'notice_version_id', 'A', NULL, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice_purpose');

-- db_iemr.t_projectconsentconfig
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_iemr', 't_projectconsentconfig',
  'ID,ProjectID,ProjectName,ServiceProviderID,Version,RegistrationConfig,RevisitConfig,Deleted,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f'')',
  'ID,ProjectID,ProjectName,ServiceProviderID,Version,RegistrationConfig,RevisitConfig,Deleted,CreatedBy,CreatedDate,ModifiedBy,LastModDate',
  'ID', 'A', NULL, b'0', 'N', 'consent-sync', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_iemr' AND TableName = 't_projectconsentconfig');
