USE db_identity;

-- Consent Manager (DPDPA): one naming style for every column of the consent tables (Consent-API feature 014,
-- specs/014-consent-column-case). The cm_ tables of V33-V39 used snake_case (consent_id, withdrawal_reason) while
-- V38 and V41 added the AMRIT audit and sync columns in PascalCase (CreatedDate, VanSerialNo), so one table mixed
-- both. Every snake_case column is renamed to PascalCase, as in the other AMRIT tables: words joined, each starting
-- with a capital, and the abbreviations ID, OTP, IP and SHA256 in capitals (consent_id -> ConsentID,
-- beneficiary_reg_id -> BeneficiaryRegID, withdrawal_reason -> WithdrawalReason).
--
-- Only names change: types, data, keys, indexes and foreign keys stay (MySQL 8 RENAME COLUMN). The generated
-- column cm_consent_purpose.current_key depends on three renamed columns, which MySQL does not allow to rename, so
-- it is dropped first and added again as CurrentKey with the same expression and the same unique key; its values are
-- computed again from the rows. The van-sync registrations of V41 (db_iemr.m_synctabledetail and
-- m_downloadmastertable) list the new names.
--
-- Safe to run again: each table renames only the columns that still have their old name (compared exactly, case
-- included), and the registrations are set to the same lists each time. Vans run the same migration; a van and its
-- central server must both have it before the next van sync, because the upload lists name the columns.

SET @dbname = 'db_identity';
SET SESSION group_concat_max_len = 1048576;

-- 1. Old and new names
DROP TEMPORARY TABLE IF EXISTS tmp_cm_column_case;
CREATE TEMPORARY TABLE tmp_cm_column_case (
  table_name VARCHAR(64) CHARACTER SET utf8mb3 COLLATE utf8mb3_bin NOT NULL,
  old_name   VARCHAR(64) CHARACTER SET utf8mb3 COLLATE utf8mb3_bin NOT NULL,
  new_name   VARCHAR(64) CHARACTER SET utf8mb3 COLLATE utf8mb3_bin NOT NULL,
  seq        INT NOT NULL,
  PRIMARY KEY (table_name, old_name)
);

INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_access_grant', 'grant_id', 'GrantID', 1),
  ('cm_access_grant', 'beneficiary_reg_id', 'BeneficiaryRegID', 2),
  ('cm_access_grant', 'grant_type', 'GrantType', 3),
  ('cm_access_grant', 'grantee_user_id', 'GranteeUserID', 4),
  ('cm_access_grant', 'grantee_name', 'GranteeName', 5),
  ('cm_access_grant', 'grantee_facility_id', 'GranteeFacilityID', 6),
  ('cm_access_grant', 'purposes', 'Purposes', 7),
  ('cm_access_grant', 'reason', 'Reason', 8),
  ('cm_access_grant', 'days', 'Days', 9),
  ('cm_access_grant', 'status', 'Status', 10),
  ('cm_access_grant', 'valid_until', 'ValidUntil', 11),
  ('cm_access_grant', 'approved_at', 'ApprovedAt', 12),
  ('cm_access_grant', 'approved_by', 'ApprovedBy', 13),
  ('cm_access_grant', 'approval_masked_phone', 'ApprovalMaskedPhone', 14),
  ('cm_access_grant', 'revoked_at', 'RevokedAt', 15),
  ('cm_access_grant', 'reviewed_by', 'ReviewedBy', 16),
  ('cm_access_grant', 'revoke_reason', 'RevokeReason', 17),
  ('cm_access_grant', 'requested_by', 'RequestedBy', 18),
  ('cm_access_grant', 'request_key', 'RequestKey', 19),
  ('cm_access_grant', 'request_hash', 'RequestHash', 20);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_audit_log', 'id', 'ID', 1),
  ('cm_audit_log', 'action', 'Action', 2),
  ('cm_audit_log', 'consent_id', 'ConsentID', 3),
  ('cm_audit_log', 'beneficiary_reg_id', 'BeneficiaryRegID', 4),
  ('cm_audit_log', 'purpose', 'Purpose', 5),
  ('cm_audit_log', 'status', 'Status', 6),
  ('cm_audit_log', 'initiator', 'Initiator', 7),
  ('cm_audit_log', 'source_ip', 'SourceIP', 8),
  ('cm_audit_log', 'created_at', 'CreatedAt', 9),
  ('cm_audit_log', 'prev_hash', 'PrevHash', 10),
  ('cm_audit_log', 'entry_hash', 'EntryHash', 11);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_consent', 'consent_id', 'ConsentID', 1),
  ('cm_consent', 'beneficiary_reg_id', 'BeneficiaryRegID', 2),
  ('cm_consent', 'event_type', 'EventType', 3),
  ('cm_consent', 'consenting_party', 'ConsentingParty', 4),
  ('cm_consent', 'notice_version_id', 'NoticeVersionID', 5),
  ('cm_consent', 'language_code', 'LanguageCode', 6),
  ('cm_consent', 'text_hash', 'TextHash', 7),
  ('cm_consent', 'channel', 'Channel', 8),
  ('cm_consent', 'mode', 'Mode', 9),
  ('cm_consent', 'captured_by', 'CapturedBy', 10),
  ('cm_consent', 'provider_service_map_id', 'ProviderServiceMapID', 11),
  ('cm_consent', 'facility_id', 'FacilityID', 12),
  ('cm_consent', 'service_point_id', 'ServicePointID', 13),
  ('cm_consent', 'service_line', 'ServiceLine', 14),
  ('cm_consent', 'device_id', 'DeviceID', 15),
  ('cm_consent', 'call_id', 'CallID', 16),
  ('cm_consent', 'captured_at', 'CapturedAt', 17),
  ('cm_consent', 'server_received_at', 'ServerReceivedAt', 18),
  ('cm_consent', 'capture_time_flagged', 'CaptureTimeFlagged', 19),
  ('cm_consent', 'sync_status', 'SyncStatus', 20),
  ('cm_consent', 'project_id', 'ProjectID', 21),
  ('cm_consent', 'config_version', 'ConfigVersion', 22),
  ('cm_consent', 'request_key', 'RequestKey', 23),
  ('cm_consent', 'request_hash', 'RequestHash', 24),
  ('cm_consent', 'withdrawal_reason', 'WithdrawalReason', 25),
  ('cm_consent', 'withdrawal_remarks', 'WithdrawalRemarks', 26);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_consent_evidence', 'evidence_id', 'EvidenceID', 1),
  ('cm_consent_evidence', 'consent_id', 'ConsentID', 2),
  ('cm_consent_evidence', 'type', 'Type', 3),
  ('cm_consent_evidence', 'file_ref', 'FileRef', 4),
  ('cm_consent_evidence', 'sha256', 'SHA256', 5),
  ('cm_consent_evidence', 'content_type', 'ContentType', 6),
  ('cm_consent_evidence', 'size_bytes', 'SizeBytes', 7),
  ('cm_consent_evidence', 'duration_sec', 'DurationSec', 8),
  ('cm_consent_evidence', 'witness_name', 'WitnessName', 9),
  ('cm_consent_evidence', 'witness_relationship', 'WitnessRelationship', 10),
  ('cm_consent_evidence', 'otp_status', 'OTPStatus', 11),
  ('cm_consent_evidence', 'masked_phone', 'MaskedPhone', 12),
  ('cm_consent_evidence', 'call_id', 'CallID', 13),
  ('cm_consent_evidence', 'uploaded_by', 'UploadedBy', 14),
  ('cm_consent_evidence', 'request_key', 'RequestKey', 15),
  ('cm_consent_evidence', 'request_hash', 'RequestHash', 16),
  ('cm_consent_evidence', 'created_at', 'CreatedAt', 17),
  ('cm_consent_evidence', 'declaration_text', 'DeclarationText', 18),
  ('cm_consent_evidence', 'declaration_wording', 'DeclarationWording', 19),
  ('cm_consent_evidence', 'declaration_app_default', 'DeclarationAppDefault', 20);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_consent_notification', 'notification_id', 'NotificationID', 1),
  ('cm_consent_notification', 'consent_id', 'ConsentID', 2),
  ('cm_consent_notification', 'channel', 'Channel', 3),
  ('cm_consent_notification', 'phone', 'Phone', 4),
  ('cm_consent_notification', 'status', 'Status', 5),
  ('cm_consent_notification', 'attempted_at', 'AttemptedAt', 6);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_consent_purpose', 'consent_purpose_id', 'ConsentPurposeID', 1),
  ('cm_consent_purpose', 'consent_id', 'ConsentID', 2),
  ('cm_consent_purpose', 'beneficiary_reg_id', 'BeneficiaryRegID', 3),
  ('cm_consent_purpose', 'purpose_code', 'PurposeCode', 4),
  ('cm_consent_purpose', 'decision', 'Decision', 5),
  ('cm_consent_purpose', 'status', 'Status', 6),
  ('cm_consent_purpose', 'version_no', 'VersionNo', 7),
  ('cm_consent_purpose', 'is_current', 'IsCurrent', 8),
  ('cm_consent_purpose', 'valid_until', 'ValidUntil', 9);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_guardian_link', 'guardian_link_id', 'GuardianLinkID', 1),
  ('cm_guardian_link', 'consent_id', 'ConsentID', 2),
  ('cm_guardian_link', 'beneficiary_reg_id', 'BeneficiaryRegID', 3),
  ('cm_guardian_link', 'guardian_type', 'GuardianType', 4),
  ('cm_guardian_link', 'guardian_name', 'GuardianName', 5),
  ('cm_guardian_link', 'guardian_phone', 'GuardianPhone', 6),
  ('cm_guardian_link', 'relationship', 'Relationship', 7),
  ('cm_guardian_link', 'verification_method', 'VerificationMethod', 8),
  ('cm_guardian_link', 'verified_at', 'VerifiedAt', 9),
  ('cm_guardian_link', 'follow_up_required', 'FollowUpRequired', 10),
  ('cm_guardian_link', 'valid_until', 'ValidUntil', 11);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_legacy_batch', 'batch_id', 'BatchID', 1),
  ('cm_legacy_batch', 'file_name', 'FileName', 2),
  ('cm_legacy_batch', 'service_provider_id', 'ServiceProviderID', 3),
  ('cm_legacy_batch', 'status', 'Status', 4),
  ('cm_legacy_batch', 'total', 'Total', 5),
  ('cm_legacy_batch', 'valid', 'Valid', 6),
  ('cm_legacy_batch', 'imported', 'Imported', 7),
  ('cm_legacy_batch', 'skipped', 'Skipped', 8),
  ('cm_legacy_batch', 'failed', 'Failed', 9),
  ('cm_legacy_batch', 'uploaded_by_user_id', 'UploadedByUserID', 10),
  ('cm_legacy_batch', 'uploaded_by', 'UploadedBy', 11),
  ('cm_legacy_batch', 'uploaded_at', 'UploadedAt', 12),
  ('cm_legacy_batch', 'imported_by', 'ImportedBy', 13),
  ('cm_legacy_batch', 'imported_at', 'ImportedAt', 14),
  ('cm_legacy_batch', 'expires_at', 'ExpiresAt', 15),
  ('cm_legacy_batch', 'request_key', 'RequestKey', 16),
  ('cm_legacy_batch', 'request_hash', 'RequestHash', 17),
  ('cm_legacy_batch', 'import_request_key', 'ImportRequestKey', 18),
  ('cm_legacy_batch', 'import_request_hash', 'ImportRequestHash', 19);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_legacy_row', 'row_id', 'RowID', 1),
  ('cm_legacy_row', 'batch_id', 'BatchID', 2),
  ('cm_legacy_row', 'row_no', 'RowNo', 3),
  ('cm_legacy_row', 'beneficiary_id', 'BeneficiaryID', 4),
  ('cm_legacy_row', 'beneficiary_reg_id', 'BeneficiaryRegID', 5),
  ('cm_legacy_row', 'consent_date', 'ConsentDate', 6),
  ('cm_legacy_row', 'purposes', 'Purposes', 7),
  ('cm_legacy_row', 'language_code', 'LanguageCode', 8),
  ('cm_legacy_row', 'mode', 'Mode', 9),
  ('cm_legacy_row', 'representative_name', 'RepresentativeName', 10),
  ('cm_legacy_row', 'representative_relationship', 'RepresentativeRelationship', 11),
  ('cm_legacy_row', 'remarks', 'Remarks', 12),
  ('cm_legacy_row', 'status', 'Status', 13),
  ('cm_legacy_row', 'reasons', 'Reasons', 14),
  ('cm_legacy_row', 'consent_id', 'ConsentID', 15);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_notice', 'notice_version_id', 'NoticeVersionID', 1),
  ('cm_notice', 'notice_code', 'NoticeCode', 2),
  ('cm_notice', 'version_no', 'VersionNo', 3),
  ('cm_notice', 'context', 'Context', 4),
  ('cm_notice', 'is_material', 'IsMaterial', 5),
  ('cm_notice', 'status', 'Status', 6),
  ('cm_notice', 'approved_by', 'ApprovedBy', 7),
  ('cm_notice', 'published_at', 'PublishedAt', 8),
  ('cm_notice', 'project_id', 'ProjectID', 9),
  ('cm_notice', 'grievance_officer_name', 'GrievanceOfficerName', 10),
  ('cm_notice', 'grievance_phone', 'GrievancePhone', 11),
  ('cm_notice', 'grievance_email', 'GrievanceEmail', 12),
  ('cm_notice', 'grievance_address', 'GrievanceAddress', 13),
  ('cm_notice', 'grievance_office_hours', 'GrievanceOfficeHours', 14);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_notice_purpose', 'notice_version_id', 'NoticeVersionID', 1),
  ('cm_notice_purpose', 'purpose_code', 'PurposeCode', 2),
  ('cm_notice_purpose', 'display_rank', 'DisplayRank', 3);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_notice_request', 'request_id', 'RequestID', 1),
  ('cm_notice_request', 'actor_user_id', 'ActorUserID', 2),
  ('cm_notice_request', 'request_key', 'RequestKey', 3),
  ('cm_notice_request', 'request_hash', 'RequestHash', 4),
  ('cm_notice_request', 'action', 'Action', 5),
  ('cm_notice_request', 'notice_version_id', 'NoticeVersionID', 6);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_notice_translation', 'translation_id', 'TranslationID', 1),
  ('cm_notice_translation', 'notice_version_id', 'NoticeVersionID', 2),
  ('cm_notice_translation', 'language_code', 'LanguageCode', 3),
  ('cm_notice_translation', 'language_name', 'LanguageName', 4),
  ('cm_notice_translation', 'body', 'Body', 5),
  ('cm_notice_translation', 'data_items', 'DataItems', 6),
  ('cm_notice_translation', 'retention', 'Retention', 7),
  ('cm_notice_translation', 'recipients', 'Recipients', 8),
  ('cm_notice_translation', 'withdrawal_info', 'WithdrawalInfo', 9),
  ('cm_notice_translation', 'grievance_info', 'GrievanceInfo', 10),
  ('cm_notice_translation', 'text_hash', 'TextHash', 11),
  ('cm_notice_translation', 'audio_ref', 'AudioRef', 12),
  ('cm_notice_translation', 'helpline_script', 'HelplineScript', 13),
  ('cm_notice_translation', 'declaration', 'Declaration', 14),
  ('cm_notice_translation', 'representative_declaration', 'RepresentativeDeclaration', 15),
  ('cm_notice_translation', 'machine_translated', 'MachineTranslated', 16),
  ('cm_notice_translation', 'source_version', 'SourceVersion', 17);
INSERT IGNORE INTO tmp_cm_column_case (table_name, old_name, new_name, seq) VALUES
  ('cm_purpose', 'purpose_id', 'PurposeID', 1),
  ('cm_purpose', 'purpose_code', 'PurposeCode', 2),
  ('cm_purpose', 'version', 'Version', 3),
  ('cm_purpose', 'name', 'Name', 4),
  ('cm_purpose', 'description', 'Description', 5),
  ('cm_purpose', 'legal_basis', 'LegalBasis', 6),
  ('cm_purpose', 'is_mandatory', 'IsMandatory', 7),
  ('cm_purpose', 'is_withdrawable', 'IsWithdrawable', 8),
  ('cm_purpose', 'validity_days', 'ValidityDays', 9),
  ('cm_purpose', 'is_active', 'IsActive', 10);

-- 2. Rename, one ALTER per table, only the columns that still have their old name

-- cm_access_grant
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_access_grant');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_access_grant ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_audit_log
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_audit_log');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_audit_log ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_consent');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_evidence
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_consent_evidence');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent_evidence ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_notification
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_consent_notification');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent_notification ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_purpose: the generated column current_key goes first (its source columns cannot be renamed under it)
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = 'cm_consent_purpose'
     AND CAST(COLUMN_NAME AS BINARY) = CAST('current_key' AS BINARY)) = 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent_purpose DROP COLUMN current_key')));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_purpose
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_consent_purpose');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent_purpose ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_consent_purpose: CurrentKey, the same expression and unique key as current_key, on the new names
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = 'cm_consent_purpose'
     AND COLUMN_NAME = 'CurrentKey') > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_consent_purpose ADD COLUMN CurrentKey VARCHAR(60) GENERATED ALWAYS AS (',
    'IF(IsCurrent = b''1'' AND BeneficiaryRegID IS NOT NULL, CONCAT(BeneficiaryRegID, '':'', PurposeCode), NULL)) ',
    'STORED AFTER ValidUntil, ADD UNIQUE KEY uk_cm_consent_purpose_current (CurrentKey)')));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_guardian_link
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_guardian_link');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_guardian_link ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_legacy_batch
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_legacy_batch');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_legacy_batch ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_legacy_row
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_legacy_row');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_legacy_row ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_notice');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_notice ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_purpose
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_notice_purpose');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_notice_purpose ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_request
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_notice_request');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_notice_request ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_notice_translation
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_notice_translation');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_notice_translation ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- cm_purpose
SET @renames = (SELECT GROUP_CONCAT(CONCAT('RENAME COLUMN `', k.old_name, '` TO `', k.new_name, '`') ORDER BY k.seq SEPARATOR ', ')
  FROM tmp_cm_column_case k JOIN INFORMATION_SCHEMA.COLUMNS c ON c.TABLE_SCHEMA = @dbname AND c.TABLE_NAME = k.table_name
   AND CAST(c.COLUMN_NAME AS BINARY) = CAST(k.old_name AS BINARY)
 WHERE k.table_name = 'cm_purpose');
SET @preparedStatement = (SELECT IF(@renames IS NULL, 'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.cm_purpose ', @renames)));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

DROP TEMPORARY TABLE tmp_cm_column_case;

-- 3. Van upload registrations (V41 part 4) with the new names
UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'ConsentID,BeneficiaryRegID,EventType,ConsentingParty,NoticeVersionID,LanguageCode,TextHash,Channel,Mode,CapturedBy,ProviderServiceMapID,FacilityID,ServicePointID,ServiceLine,DeviceID,CallID,CapturedAt,ServerReceivedAt,CaptureTimeFlagged,SyncStatus,ProjectID,ConfigVersion,RequestKey,RequestHash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,WithdrawalReason,WithdrawalRemarks,ReservedForChange',
       VanColumnName = 'ConsentID,BeneficiaryRegID,EventType,ConsentingParty,NoticeVersionID,LanguageCode,TextHash,Channel,Mode,CapturedBy,ProviderServiceMapID,FacilityID,ServicePointID,ServiceLine,DeviceID,CallID,date_format(CapturedAt,''%Y-%m-%d %H:%i:%s.%f''),date_format(ServerReceivedAt,''%Y-%m-%d %H:%i:%s.%f''),CaptureTimeFlagged,SyncStatus,ProjectID,ConfigVersion,RequestKey,RequestHash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,WithdrawalReason,WithdrawalRemarks,ReservedForChange',
       VanAutoIncColumnName = 'VanSerialNo'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'ConsentID,BeneficiaryRegID,PurposeCode,Decision,Status,VersionNo,IsCurrent,ValidUntil,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ReservedForChange',
       VanColumnName = 'ConsentPurposeID,ConsentID,BeneficiaryRegID,PurposeCode,Decision,Status,VersionNo,IsCurrent,date_format(ValidUntil,''%Y-%m-%d %H:%i:%s.%f''),Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ReservedForChange',
       VanAutoIncColumnName = 'ConsentPurposeID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_purpose';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'ConsentID,BeneficiaryRegID,GuardianType,GuardianName,GuardianPhone,Relationship,VerificationMethod,VerifiedAt,FollowUpRequired,ValidUntil,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
       VanColumnName = 'GuardianLinkID,ConsentID,BeneficiaryRegID,GuardianType,GuardianName,GuardianPhone,Relationship,VerificationMethod,date_format(VerifiedAt,''%Y-%m-%d %H:%i:%s.%f''),FollowUpRequired,date_format(ValidUntil,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
       VanAutoIncColumnName = 'GuardianLinkID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_guardian_link';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'EvidenceID,ConsentID,Type,SHA256,ContentType,SizeBytes,DurationSec,WitnessName,WitnessRelationship,OTPStatus,MaskedPhone,CallID,UploadedBy,RequestKey,RequestHash,CreatedAt,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,DeclarationText,DeclarationWording,DeclarationAppDefault,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
       VanColumnName = 'EvidenceID,ConsentID,Type,SHA256,ContentType,SizeBytes,DurationSec,WitnessName,WitnessRelationship,OTPStatus,MaskedPhone,CallID,UploadedBy,RequestKey,RequestHash,date_format(CreatedAt,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,DeclarationText,DeclarationWording,DeclarationAppDefault,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
       VanAutoIncColumnName = 'VanSerialNo'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_evidence';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'ConsentID,Channel,Phone,Status,AttemptedAt,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
       VanColumnName = 'NotificationID,ConsentID,Channel,Phone,Status,date_format(AttemptedAt,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
       VanAutoIncColumnName = 'NotificationID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_notification';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'GrantID,BeneficiaryRegID,GrantType,GranteeUserID,GranteeName,GranteeFacilityID,Purposes,Reason,Days,Status,ValidUntil,ApprovedAt,ApprovedBy,ApprovalMaskedPhone,RevokedAt,ReviewedBy,RevokeReason,RequestedBy,RequestKey,RequestHash,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,ReservedForChange',
       VanColumnName = 'GrantID,BeneficiaryRegID,GrantType,GranteeUserID,GranteeName,GranteeFacilityID,Purposes,Reason,Days,Status,date_format(ValidUntil,''%Y-%m-%d %H:%i:%s.%f''),date_format(ApprovedAt,''%Y-%m-%d %H:%i:%s.%f''),ApprovedBy,ApprovalMaskedPhone,date_format(RevokedAt,''%Y-%m-%d %H:%i:%s.%f''),ReviewedBy,RevokeReason,RequestedBy,RequestKey,RequestHash,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),ReservedForChange',
       VanAutoIncColumnName = 'VanSerialNo'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_access_grant';

UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = 'Action,ConsentID,BeneficiaryRegID,Purpose,Status,Initiator,SourceIP,CreatedAt,PrevHash,EntryHash,Processed,VanSerialNo,VanID,VehicalNo,ParkingPlaceID,SyncedBy,SyncedDate,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ReservedForChange',
       VanColumnName = 'ID,Action,ConsentID,BeneficiaryRegID,Purpose,Status,Initiator,SourceIP,date_format(CreatedAt,''%Y-%m-%d %H:%i:%s.%f''),PrevHash,EntryHash,Processed,VanID,VehicalNo,ParkingPlaceID,SyncedBy,date_format(SyncedDate,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ReservedForChange',
       VanAutoIncColumnName = 'ID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_audit_log';

-- 4. Download masters registrations (V41 part 5) with the new names
UPDATE db_iemr.m_downloadmastertable
   SET ServerColumnName = 'PurposeID,PurposeCode,Version,Name,Description,LegalBasis,IsMandatory,IsWithdrawable,ValidityDays,IsActive,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
       VanColumnName = 'PurposeID,PurposeCode,Version,Name,Description,LegalBasis,IsMandatory,IsWithdrawable,ValidityDays,IsActive,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
       AutoIncColumnName = 'PurposeID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_purpose';

UPDATE db_iemr.m_downloadmastertable
   SET ServerColumnName = 'NoticeVersionID,NoticeCode,VersionNo,Context,IsMaterial,Status,ApprovedBy,date_format(PublishedAt,''%Y-%m-%d %H:%i:%s.%f''),CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,ProjectID,GrievanceOfficerName,GrievancePhone,GrievanceEmail,GrievanceAddress,GrievanceOfficeHours',
       VanColumnName = 'NoticeVersionID,NoticeCode,VersionNo,Context,IsMaterial,Status,ApprovedBy,PublishedAt,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,ProjectID,GrievanceOfficerName,GrievancePhone,GrievanceEmail,GrievanceAddress,GrievanceOfficeHours',
       AutoIncColumnName = 'NoticeVersionID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice';

UPDATE db_iemr.m_downloadmastertable
   SET ServerColumnName = 'TranslationID,NoticeVersionID,LanguageCode,LanguageName,Body,DataItems,Retention,Recipients,WithdrawalInfo,GrievanceInfo,TextHash,AudioRef,HelplineScript,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Declaration,RepresentativeDeclaration,MachineTranslated,SourceVersion',
       VanColumnName = 'TranslationID,NoticeVersionID,LanguageCode,LanguageName,Body,DataItems,Retention,Recipients,WithdrawalInfo,GrievanceInfo,TextHash,AudioRef,HelplineScript,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Declaration,RepresentativeDeclaration,MachineTranslated,SourceVersion',
       AutoIncColumnName = 'TranslationID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice_translation';

UPDATE db_iemr.m_downloadmastertable
   SET ServerColumnName = 'NoticeVersionID,PurposeCode,DisplayRank,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
       VanColumnName = 'NoticeVersionID,PurposeCode,DisplayRank,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
       AutoIncColumnName = 'NoticeVersionID'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice_purpose';
