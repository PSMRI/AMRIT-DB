USE db_identity;

-- Consent Manager (DPDPA): protect the hash-chained consent audit log (Consent-API feature 023,
-- specs/023-audit-log-integrity; constitution: cm_audit_log is append-only and nobody can change an entry later).
--
-- 1. Nobody can delete an entry: the delete trigger refuses every DELETE.
-- 2. Nobody can change what an entry recorded: the update trigger refuses an UPDATE that changes any audited column
--    (ID, Action, ConsentID, BeneficiaryRegID, Purpose, Status, Initiator, SourceIP, CreatedAt, PrevHash, EntryHash,
--    VanID). The van sync still updates its own columns (Processed, SyncedBy, SyncedDate, VanSerialNo, CentralID ...),
--    and the V44 trigger trg_sync_edit_cm_audit_log keeps working beside this one.
-- 3. Indexes on EntryHash (the integrity check finds an entry's predecessor) and BeneficiaryRegID (the DPO export
--    reads one patient's entries).
--
-- Applies to everyone, the application user included. Vans run the same migration. Safe to run again.

SET @dbname = 'db_identity';
SET @tablename = 'cm_audit_log';

SET @indexname = 'idx_cm_audit_log_entry_hash';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.STATISTICS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND INDEX_NAME = @indexname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD INDEX ', @indexname, ' (EntryHash)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @indexname = 'idx_cm_audit_log_ben';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.STATISTICS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND INDEX_NAME = @indexname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD INDEX ', @indexname, ' (BeneficiaryRegID)')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

DROP TRIGGER IF EXISTS `trg_cm_audit_log_no_delete`;
CREATE TRIGGER `trg_cm_audit_log_no_delete` BEFORE DELETE ON `cm_audit_log` FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cm_audit_log is append-only: entries cannot be deleted';

DROP TRIGGER IF EXISTS `trg_cm_audit_log_no_change`;

DELIMITER $$

CREATE TRIGGER `trg_cm_audit_log_no_change` BEFORE UPDATE ON `cm_audit_log` FOR EACH ROW
BEGIN
  IF NOT (NEW.ID <=> OLD.ID
      AND NEW.Action <=> OLD.Action
      AND NEW.ConsentID <=> OLD.ConsentID
      AND NEW.BeneficiaryRegID <=> OLD.BeneficiaryRegID
      AND NEW.Purpose <=> OLD.Purpose
      AND NEW.Status <=> OLD.Status
      AND NEW.Initiator <=> OLD.Initiator
      AND NEW.SourceIP <=> OLD.SourceIP
      AND NEW.CreatedAt <=> OLD.CreatedAt
      AND NEW.PrevHash <=> OLD.PrevHash
      AND NEW.EntryHash <=> OLD.EntryHash
      AND NEW.VanID <=> OLD.VanID) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cm_audit_log is append-only: audited columns cannot be changed';
  END IF;
END$$

DELIMITER ;
