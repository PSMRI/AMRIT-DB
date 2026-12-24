USE db_identity;

-- Consent Manager (DPDPA): consent purposes are configured from Admin-UI through Admin-API instead of seed scripts
-- (Consent-API features 015 and 016, specs/015-purpose-admin, specs/016-serviceline-purposes).
--
-- 1. cm_purpose_serviceline: the service lines each purpose is mapped to (one row per code and service line). It is
--    the single source of the purposes each application's consent screen shows (MMU, TM, HWC, FLW); cm_notice_purpose
--    is read only when an application sends no service line or none is mapped yet, and for older consents.
-- 2. At most one active version per code: Admin-API adds a version on every change, and Consent-API reads "the latest
--    active version" of each code.
-- 3. cm_consent_purpose.PurposeVersion: the cm_purpose version the patient was shown when the decision was taken, now
--    that the notice version no longer fixes the purposes. Empty on older rows and on preference/withdrawal rows.
-- 4. The van upload registration of cm_consent_purpose (V41, renamed by V43) lists PurposeVersion.
-- 5. cm_purpose_serviceline becomes a download master, so vans show the same purposes offline.
--
-- The purposes seeded before this migration are mapped from the screen, because m_servicemaster IDs differ between
-- deployments. Vans run the same migration; a van and its central server must both have it before the next van sync,
-- because the upload list names PurposeVersion. Safe to run again.

SET @dbname = 'db_identity';

-- 1. Service lines of each purpose. Same standard (V38) and sync (V41) columns as every other cm_ table.
CREATE TABLE IF NOT EXISTS cm_purpose_serviceline (
  PurposeServiceLineID  BIGINT       NOT NULL AUTO_INCREMENT,
  PurposeCode           VARCHAR(20)  NOT NULL,
  ServiceID             INT          NOT NULL COMMENT 'db_iemr.m_servicemaster.ServiceID',
  ServiceLine           VARCHAR(50)  NOT NULL COMMENT 'm_servicemaster.ServiceName when mapped; Consent-API looks purposes up by it',
  CreatedBy             VARCHAR(50)  NOT NULL,
  CreatedDate           DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  ModifiedBy            VARCHAR(50)  NULL,
  LastModDate           DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  Deleted               BIT(1)       NOT NULL DEFAULT b'0',
  Processed             CHAR(4)      NOT NULL DEFAULT 'N',
  VanSerialNo           BIGINT       NULL,
  VanID                 INT          NULL,
  VehicalNo             VARCHAR(30)  NULL,
  ParkingPlaceID        INT          NULL,
  SyncedBy              VARCHAR(30)  NULL,
  SyncedDate            DATETIME     NULL,
  SyncFailureReason     VARCHAR(500) NULL,
  ReservedForChange     VARCHAR(30)  NULL,
  DownSynced            CHAR(1)      NOT NULL DEFAULT 'N' COMMENT 'N never sent / P delivered / U update pending / F conflict',
  DownSyncDate          DATETIME     NULL,
  DownSyncFailureReason VARCHAR(255) NULL,
  LastDownSyncDate      DATETIME     NULL,
  CentralID             BIGINT       NULL COMMENT 'primary key of this row in the central DB',
  PRIMARY KEY (PurposeServiceLineID),
  UNIQUE KEY uk_cm_purpose_serviceline (PurposeCode, ServiceID),
  KEY ix_cm_purpose_serviceline_service (ServiceID),
  KEY ix_cm_purpose_serviceline_name (ServiceLine, Deleted)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. At most one active version per code: if a code has more than one active version, only the highest stays
-- active. No row changes on the current data (each seeded code has one version).
UPDATE cm_purpose p
  JOIN (SELECT PurposeCode, MAX(Version) AS MaxVersion
          FROM cm_purpose
         WHERE IsActive = b'1' AND Deleted = b'0'
         GROUP BY PurposeCode
        HAVING COUNT(*) > 1) m
    ON m.PurposeCode = p.PurposeCode
   SET p.IsActive = b'0', p.ModifiedBy = 'consent-purpose-admin', p.Processed = 'N'
 WHERE p.IsActive = b'1' AND p.Deleted = b'0' AND p.Version < m.MaxVersion;

-- 3. PurposeVersion on cm_consent_purpose
SET @tablename = 'cm_consent_purpose';
SET @columnname = 'PurposeVersion';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN PurposeVersion INT NULL COMMENT ''cm_purpose.Version shown when the decision was taken'' AFTER PurposeCode')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. Van upload list of cm_consent_purpose (V43 list + PurposeVersion)
UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'ConsentID,BeneficiaryRegID,PurposeCode,PurposeVersion,Decision,Status,VersionNo,IsCurrent,ValidUntil,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ReservedForChange',
       VanColumnName = 'ConsentPurposeID,ConsentID,BeneficiaryRegID,PurposeCode,PurposeVersion,Decision,Status,VersionNo,IsCurrent,date_format(ValidUntil,''%Y-%m-%d %H:%i:%s.%f''),Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ReservedForChange',
       VanAutoIncColumnName = 'ConsentPurposeID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_purpose';

-- 5. Download master (central -> van), same form as the V41/V43 consent masters: primary key first, datetimes as
-- text on the server list, plain names on the van list, sync columns left out. Removed mappings come down with
-- Deleted = 1.
INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_purpose_serviceline',
  'PurposeServiceLineID,PurposeCode,ServiceID,ServiceLine,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
  'PurposeServiceLineID,PurposeCode,ServiceID,ServiceLine,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
  'PurposeServiceLineID', 'A', NULL, b'0', 'N', 'consent-purpose-admin', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_purpose_serviceline');
