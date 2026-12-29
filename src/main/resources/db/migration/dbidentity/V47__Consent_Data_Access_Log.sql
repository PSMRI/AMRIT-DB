USE db_identity;

-- Consent Manager (DPDPA): the data-access log (Consent-API feature 022, specs/022-data-access-log; proposal
-- cm_data_access_log, constitution: every allowed or denied access to patient data is logged).
--
-- One row per view, edit or print of a patient record, allowed or denied: the user, the patient, the service line and
-- screen, the action, the purpose, the decision and the time. Apps send the entries to Consent-API (API 27 online,
-- API 28 FLW mobile batch upload); each entry carries a client event ID, so a resend is stored once.
--
-- Append-only: the triggers below refuse every UPDATE and DELETE, for the application user and everyone else, so the
-- log is kept (at least 1 year, DPDP Rules). Removing entries older than the retention period is a DBA task: drop the
-- delete trigger, delete, and create it again.
--
-- Central only: not uploaded by vans and not a download master. Vans run the same migration. Safe to run again.

CREATE TABLE IF NOT EXISTS cm_data_access_log (
  DataAccessLogID       BIGINT       NOT NULL AUTO_INCREMENT COMMENT 'server order of arrival (serverSeq)',
  ClientEventID         VARCHAR(64)  NOT NULL COMMENT 'made by the app; one row per user and client event ID',
  UserID                BIGINT       NOT NULL COMMENT 'the AMRIT user who viewed, edited or printed (from the login)',
  BeneficiaryRegID      BIGINT       NOT NULL,
  ServiceLine           VARCHAR(30)  NOT NULL COMMENT 'MMU, TM, HWC, FLW, 104, 1097 ...',
  Screen                VARCHAR(50)  NOT NULL COMMENT 'screen or service code, set by the app (ANC_VISIT, CASE_SHEET ...)',
  AccessAction          VARCHAR(10)  NOT NULL COMMENT 'VIEW, EDIT or PRINT',
  PurposeCode           VARCHAR(20)  NULL COMMENT 'cm_purpose code the access was for, when known',
  Decision              VARCHAR(10)  NOT NULL COMMENT 'ALLOWED or DENIED',
  DenialReason          VARCHAR(50)  NULL COMMENT 'code, only when DENIED (CONSENT_WITHDRAWN, CONSENT_NOT_FOUND ...)',
  OccurredAt            DATETIME(3)  NOT NULL COMMENT 'device or app time of the access (UTC)',
  ServerReceivedAt      DATETIME(3)  NOT NULL COMMENT 'when Consent-API stored it (UTC)',
  SourceIP              VARCHAR(45)  NULL,
  RequestHash           CHAR(64)     NOT NULL COMMENT 'SHA-256 of the entry as sent: a resend with other content is refused',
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
  PRIMARY KEY (DataAccessLogID),
  UNIQUE KEY uk_cm_data_access_log_event (UserID, ClientEventID),
  KEY idx_cm_data_access_log_ben (BeneficiaryRegID, OccurredAt),
  KEY idx_cm_data_access_log_user (UserID, OccurredAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TRIGGER IF EXISTS `trg_cm_data_access_log_no_update`;
CREATE TRIGGER `trg_cm_data_access_log_no_update` BEFORE UPDATE ON `cm_data_access_log` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cm_data_access_log is append-only: entries cannot be changed';

DROP TRIGGER IF EXISTS `trg_cm_data_access_log_no_delete`;
CREATE TRIGGER `trg_cm_data_access_log_no_delete` BEFORE DELETE ON `cm_data_access_log` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cm_data_access_log is append-only: entries cannot be deleted';
