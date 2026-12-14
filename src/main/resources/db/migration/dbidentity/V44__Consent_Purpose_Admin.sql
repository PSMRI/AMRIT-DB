USE db_identity;

-- Consent Manager (DPDPA): consent purposes are configured from Admin-UI through Admin-API instead of seed scripts
-- (Consent-API feature 015, specs/015-purpose-admin). Admin-API writes cm_purpose: a change to a purpose adds a new
-- version, and only the newest version of a code is active, because Consent-API reads "the latest active version"
-- of each code. Each purpose is mapped to the service lines it applies to (cm_purpose_serviceline, global, one
-- mapping per code). Consent capture, notices and van sync do not read the mapping: the table stays at central and
-- is not registered for van sync. The purposes seeded before this migration are mapped from the screen, because
-- m_servicemaster IDs differ between deployments.
--
-- Safe to run again.

-- 1. Service lines of each purpose. Same standard (V38) and sync (V41) columns as every other cm_ table.
CREATE TABLE IF NOT EXISTS cm_purpose_serviceline (
  PurposeServiceLineID  BIGINT       NOT NULL AUTO_INCREMENT,
  PurposeCode           VARCHAR(20)  NOT NULL,
  ServiceID             INT          NOT NULL COMMENT 'db_iemr.m_servicemaster.ServiceID',
  ServiceLine           VARCHAR(50)  NOT NULL COMMENT 'm_servicemaster.ServiceName when mapped',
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
  KEY ix_cm_purpose_serviceline_service (ServiceID)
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
