-- MMU data sync run history. MMU-API on a van / camp laptop writes one row per sync run and one row
-- per section of that run (documents, each uploaded table, each download), as the run goes. The
-- Data Sync screen reads them to show what the last runs did after a restart.
--
-- Local to each server and never synced (do not add these tables to m_synctabledetail). On central
-- they stay empty.

CREATE TABLE IF NOT EXISTS `t_sync_run` (
  `SyncRunID`   BIGINT       NOT NULL AUTO_INCREMENT,
  `TriggerType` VARCHAR(20)  NOT NULL COMMENT 'MANUAL, ONLINE, SCHEDULE or LOGIN',
  `Scope`       VARCHAR(20)  NOT NULL COMMENT 'UPLOAD, NIKSHAY_FAILED, INVENTORY, MASTERS or DOWNSYNC',
  `StartedBy`   VARCHAR(100) NULL,
  `StartedAt`   DATETIME     NOT NULL,
  `FinishedAt`  DATETIME     NULL,
  `Outcome`     VARCHAR(20)  NOT NULL COMMENT 'RUNNING, SUCCESS, PARTIAL, FAILED, INTERRUPTED or CANCELLED',
  `CurrentStep` VARCHAR(30)  NULL,
  `Message`     VARCHAR(500) NULL,
  `Total`       INT          NOT NULL DEFAULT 0,
  `Done`        INT          NOT NULL DEFAULT 0,
  `Rejected`    INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (`SyncRunID`),
  KEY `idx_sync_run_started` (`StartedAt`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `t_sync_run_item` (
  `SyncRunItemID` BIGINT       NOT NULL AUTO_INCREMENT,
  `SyncRunID`     BIGINT       NOT NULL,
  `SeqNo`         INT          NOT NULL,
  `Step`          VARCHAR(30)  NOT NULL COMMENT 'DOCUMENTS, RECORDS, BENID, NIKSHAY_FAILED, INVENTORY, MASTERS or DOWNSYNC',
  `GroupName`     VARCHAR(100) NULL,
  `SchemaName`    VARCHAR(64)  NULL,
  `TableName`     VARCHAR(64)  NULL,
  `Status`        VARCHAR(20)  NOT NULL COMMENT 'PENDING, RUNNING, DONE, PARTIAL, FAILED or SKIPPED',
  `Total`         INT          NOT NULL DEFAULT 0,
  `Done`          INT          NOT NULL DEFAULT 0,
  `Accepted`      INT          NOT NULL DEFAULT 0,
  `Rejected`      INT          NOT NULL DEFAULT 0,
  `FirstReason`   VARCHAR(500) NULL,
  `StartedAt`     DATETIME     NULL,
  `FinishedAt`    DATETIME     NULL,
  PRIMARY KEY (`SyncRunItemID`),
  KEY `idx_sync_run_item_run` (`SyncRunID`, `SeqNo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
