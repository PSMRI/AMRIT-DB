USE db_iemr;

-- Consent Manager (DPDPA): common AMRIT audit and sync columns on the project consent configuration tables
-- (Consent-API feature 011, specs/011-consent-offline-sync). t_projectconsentconfig is downloaded to vans as a MASTER
-- table (registered in dbidentity V41) so the consent screen works offline; both tables now carry the same common
-- columns as the other synced tables.
-- Same pattern as dbidentity V38: each table is altered only if its new columns are not there yet, so the script
-- can be run again safely. Nothing is dropped or renamed, and no personal data is added.
--
-- 1. t_projectconsentconfig (already has Deleted, ModifiedBy, LastModDate) gets Processed, VanSerialNo, VanID,
--    VehicalNo, ParkingPlaceID, SyncedBy, SyncedDate, SyncFailureReason, ReservedForChange.
-- 2. t_projectconsentconfighistory gets Deleted, ModifiedBy, LastModDate and the same sync columns.

SET @dbname = 'db_iemr';

-- 1. t_projectconsentconfig
SET @tablename = 't_projectconsentconfig';
SET @columnname = 'Processed';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN Processed CHAR(4) NOT NULL DEFAULT ''N'', ADD COLUMN VanSerialNo BIGINT NULL, ADD COLUMN VanID INT NULL, ADD COLUMN VehicalNo VARCHAR(30) NULL, ADD COLUMN ParkingPlaceID INT NULL, ADD COLUMN SyncedBy VARCHAR(30) NULL, ADD COLUMN SyncedDate DATETIME NULL, ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. t_projectconsentconfighistory
SET @tablename = 't_projectconsentconfighistory';
SET @columnname = 'Processed';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN Deleted BIT(1) NOT NULL DEFAULT b''0'', ADD COLUMN ModifiedBy VARCHAR(50) NULL, ADD COLUMN LastModDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, ADD COLUMN Processed CHAR(4) NOT NULL DEFAULT ''N'', ADD COLUMN VanSerialNo BIGINT NULL, ADD COLUMN VanID INT NULL, ADD COLUMN VehicalNo VARCHAR(30) NULL, ADD COLUMN ParkingPlaceID INT NULL, ADD COLUMN SyncedBy VARCHAR(30) NULL, ADD COLUMN SyncedDate DATETIME NULL, ADD COLUMN SyncFailureReason VARCHAR(500) NULL, ADD COLUMN ReservedForChange VARCHAR(30) NULL')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
