USE db_identity;

-- Consent Manager (DPDPA): consent messages and recordings in every configured language, set up from Admin-UI through
-- Admin-API (Consent-API feature 018, specs/018-project-languages).
--
-- 1. cm_language: the languages a project can choose: English and the 22 scheduled languages. English and Hindi are
--    mandatory in every project. Script and text direction tell the apps how to show the text (Urdu, Kashmiri and
--    Sindhi are right to left).
-- 2. cm_notice_translation: a recording for the patient declaration and for the guardian message (AudioRef stays the
--    consent message recording), the SHA-256 of each recording, and TextHashVersion: 2 = the hash also covers the
--    patient declaration and the guardian message (Consent-API sets it on publish), 1 = older rows.
-- 3. cm_purpose_translation: purpose name and description per language, for one purpose version (cm_purpose.PurposeID).
-- 4. Download masters, so vans show the same languages, messages and purposes offline.
-- 5. cm_consent_evidence: each playback of a consent recording is kept as consent evidence (Consent-API feature 019,
--    specs/019-audio-playback-evidence), type AUDIO_PLAYBACK: AudioType (MESSAGE, DECLARATION or GUARDIAN),
--    PlaybackStartedAt and PlaybackEndedAt (device time), PlayedToEnd; DurationSec = seconds played, SHA256 = the
--    recording's SHA-256. The van upload (m_synctabledetail) lists the new columns.
--
-- Numbered V46: V44 on main is Sync_Edit_Resync_Triggers; the purpose admin migration (branch nd/vs/admin_consent,
-- still V44 there) must become V45 before merging. Vans run the same migration. Safe to run again.

SET @dbname = 'db_identity';

-- 1. Language master. Same standard (V38) and sync (V41) columns as every other cm_ table.
CREATE TABLE IF NOT EXISTS cm_language (
  LanguageID            BIGINT       NOT NULL AUTO_INCREMENT,
  LanguageCode          VARCHAR(10)  NOT NULL COMMENT 'ISO 639 code used by every consent API (en, hi, ta, kok)',
  LanguageName          VARCHAR(50)  NOT NULL COMMENT 'English name',
  NativeName            VARCHAR(50)  NOT NULL,
  Script                VARCHAR(30)  NOT NULL,
  TextDirection         CHAR(3)      NOT NULL DEFAULT 'LTR' COMMENT 'LTR or RTL',
  IsMandatory           BIT(1)       NOT NULL DEFAULT b'0' COMMENT 'always in every project (en, hi)',
  DisplayRank           INT          NOT NULL,
  IsActive              BIT(1)       NOT NULL DEFAULT b'1',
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
  PRIMARY KEY (LanguageID),
  UNIQUE KEY uk_cm_language_code (LanguageCode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO cm_language (LanguageCode, LanguageName, NativeName, Script, TextDirection, IsMandatory, DisplayRank, CreatedBy)
SELECT v.code, v.name, v.native, v.script, v.dir, v.mandatory, v.rnk, 'consent-languages'
  FROM (
    SELECT 'en' code, 'English' name, 'English' native, 'Latin' script, 'LTR' dir, b'1' mandatory, 1 rnk
    UNION ALL SELECT 'hi', 'Hindi', 'हिन्दी', 'Devanagari', 'LTR', b'1', 2
    UNION ALL SELECT 'as', 'Assamese', 'অসমীয়া', 'Bengali-Assamese', 'LTR', b'0', 3
    UNION ALL SELECT 'bn', 'Bengali', 'বাংলা', 'Bengali-Assamese', 'LTR', b'0', 4
    UNION ALL SELECT 'brx', 'Bodo', 'बड़ो', 'Devanagari', 'LTR', b'0', 5
    UNION ALL SELECT 'doi', 'Dogri', 'डोगरी', 'Devanagari', 'LTR', b'0', 6
    UNION ALL SELECT 'gu', 'Gujarati', 'ગુજરાતી', 'Gujarati', 'LTR', b'0', 7
    UNION ALL SELECT 'kn', 'Kannada', 'ಕನ್ನಡ', 'Kannada', 'LTR', b'0', 8
    UNION ALL SELECT 'ks', 'Kashmiri', 'کٲشُر', 'Perso-Arabic', 'RTL', b'0', 9
    UNION ALL SELECT 'kok', 'Konkani', 'कोंकणी', 'Devanagari', 'LTR', b'0', 10
    UNION ALL SELECT 'mai', 'Maithili', 'मैथिली', 'Devanagari', 'LTR', b'0', 11
    UNION ALL SELECT 'ml', 'Malayalam', 'മലയാളം', 'Malayalam', 'LTR', b'0', 12
    UNION ALL SELECT 'mni', 'Manipuri', 'ꯃꯤꯇꯩꯂꯣꯟ', 'Meitei Mayek', 'LTR', b'0', 13
    UNION ALL SELECT 'mr', 'Marathi', 'मराठी', 'Devanagari', 'LTR', b'0', 14
    UNION ALL SELECT 'ne', 'Nepali', 'नेपाली', 'Devanagari', 'LTR', b'0', 15
    UNION ALL SELECT 'or', 'Odia', 'ଓଡ଼ିଆ', 'Odia', 'LTR', b'0', 16
    UNION ALL SELECT 'pa', 'Punjabi', 'ਪੰਜਾਬੀ', 'Gurmukhi', 'LTR', b'0', 17
    UNION ALL SELECT 'sa', 'Sanskrit', 'संस्कृतम्', 'Devanagari', 'LTR', b'0', 18
    UNION ALL SELECT 'sat', 'Santali', 'ᱥᱟᱱᱛᱟᱲᱤ', 'Ol Chiki', 'LTR', b'0', 19
    UNION ALL SELECT 'sd', 'Sindhi', 'سنڌي', 'Perso-Arabic', 'RTL', b'0', 20
    UNION ALL SELECT 'ta', 'Tamil', 'தமிழ்', 'Tamil', 'LTR', b'0', 21
    UNION ALL SELECT 'te', 'Telugu', 'తెలుగు', 'Telugu', 'LTR', b'0', 22
    UNION ALL SELECT 'ur', 'Urdu', 'اردو', 'Perso-Arabic', 'RTL', b'0', 23
  ) v
 WHERE NOT EXISTS (SELECT 1 FROM cm_language l WHERE l.LanguageCode = v.code);

-- 2. Recordings and hash version on cm_notice_translation (one statement per column, skipped when present).
SET @tablename = 'cm_notice_translation';

SET @columnname = 'DeclarationAudioRef';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN DeclarationAudioRef VARCHAR(255) NULL COMMENT ''recording of the patient declaration'' AFTER AudioRef')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @columnname = 'RepresentativeDeclarationAudioRef';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN RepresentativeDeclarationAudioRef VARCHAR(255) NULL COMMENT ''recording of the guardian message'' AFTER DeclarationAudioRef')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @columnname = 'AudioSHA256';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN AudioSHA256 CHAR(64) NULL AFTER RepresentativeDeclarationAudioRef, ADD COLUMN DeclarationAudioSHA256 CHAR(64) NULL AFTER AudioSHA256, ADD COLUMN RepresentativeDeclarationAudioSHA256 CHAR(64) NULL AFTER DeclarationAudioSHA256')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @columnname = 'TextHashVersion';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN TextHashVersion TINYINT NOT NULL DEFAULT 1 COMMENT ''1 = six notice sections; 2 = also declaration and guardian message'' AFTER TextHash')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. Purpose name and description per language, for one purpose version.
CREATE TABLE IF NOT EXISTS cm_purpose_translation (
  PurposeTranslationID  BIGINT       NOT NULL AUTO_INCREMENT,
  PurposeID             BIGINT       NOT NULL COMMENT 'cm_purpose.PurposeID (one version of a code)',
  PurposeCode           VARCHAR(20)  NOT NULL,
  LanguageCode          VARCHAR(10)  NOT NULL,
  Name                  VARCHAR(200) NOT NULL,
  Description           TEXT         NULL,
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
  PRIMARY KEY (PurposeTranslationID),
  UNIQUE KEY uk_cm_purpose_translation (PurposeID, LanguageCode),
  KEY ix_cm_purpose_translation_code (PurposeCode, LanguageCode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. Download masters (central -> van), same form as V41/V43/V44: primary key first, datetimes as text on the
-- server list, plain names on the van list, sync columns left out.
UPDATE db_iemr.m_downloadmastertable
   SET ServerColumnName = 'TranslationID,NoticeVersionID,LanguageCode,LanguageName,Body,DataItems,Retention,Recipients,WithdrawalInfo,GrievanceInfo,TextHash,TextHashVersion,AudioRef,DeclarationAudioRef,RepresentativeDeclarationAudioRef,AudioSHA256,DeclarationAudioSHA256,RepresentativeDeclarationAudioSHA256,HelplineScript,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted,Declaration,RepresentativeDeclaration,MachineTranslated,SourceVersion',
       VanColumnName = 'TranslationID,NoticeVersionID,LanguageCode,LanguageName,Body,DataItems,Retention,Recipients,WithdrawalInfo,GrievanceInfo,TextHash,TextHashVersion,AudioRef,DeclarationAudioRef,RepresentativeDeclarationAudioRef,AudioSHA256,DeclarationAudioSHA256,RepresentativeDeclarationAudioSHA256,HelplineScript,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted,Declaration,RepresentativeDeclaration,MachineTranslated,SourceVersion'
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_notice_translation';

INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_language',
  'LanguageID,LanguageCode,LanguageName,NativeName,Script,TextDirection,IsMandatory,DisplayRank,IsActive,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
  'LanguageID,LanguageCode,LanguageName,NativeName,Script,TextDirection,IsMandatory,DisplayRank,IsActive,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
  'LanguageID', 'A', NULL, b'0', 'N', 'consent-languages', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_language');

INSERT INTO db_iemr.m_downloadmastertable
  (SchemaName, TableName, ServerColumnName, VanColumnName, AutoIncColumnName, MasterType, LastDownloadDate, Deleted,
   Processed, CreatedBy, CreatedDate)
SELECT 'db_identity', 'cm_purpose_translation',
  'PurposeTranslationID,PurposeID,PurposeCode,LanguageCode,Name,Description,CreatedBy,date_format(CreatedDate,''%Y-%m-%d %H:%i:%s.%f''),ModifiedBy,date_format(LastModDate,''%Y-%m-%d %H:%i:%s.%f''),Deleted',
  'PurposeTranslationID,PurposeID,PurposeCode,LanguageCode,Name,Description,CreatedBy,CreatedDate,ModifiedBy,LastModDate,Deleted',
  'PurposeTranslationID', 'A', NULL, b'0', 'N', 'consent-languages', NOW()
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM db_iemr.m_downloadmastertable WHERE SchemaName = 'db_identity' AND TableName = 'cm_purpose_translation');

-- 5. Audio playback evidence on cm_consent_evidence (one statement, skipped when the columns are present).
SET @tablename = 'cm_consent_evidence';

SET @columnname = 'AudioType';
SET @preparedStatement = (SELECT IF(
  (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = @dbname AND TABLE_NAME = @tablename AND COLUMN_NAME = @columnname) > 0,
  'SELECT 1',
  CONCAT('ALTER TABLE ', @dbname, '.', @tablename, ' ADD COLUMN AudioType VARCHAR(15) NULL COMMENT ''AUDIO_PLAYBACK: MESSAGE, DECLARATION or GUARDIAN'', ADD COLUMN PlaybackStartedAt DATETIME(3) NULL COMMENT ''AUDIO_PLAYBACK: device time play started'', ADD COLUMN PlaybackEndedAt DATETIME(3) NULL COMMENT ''AUDIO_PLAYBACK: device time play stopped or ended'', ADD COLUMN PlayedToEnd BIT(1) NULL COMMENT ''AUDIO_PLAYBACK: 1 = played to the end''')
));
PREPARE stmt FROM @preparedStatement;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Van upload of cm_consent_evidence: the four playback columns appended to its lists (once).
UPDATE db_iemr.m_synctabledetail
   SET ServerColumnName = CONCAT(ServerColumnName, ',AudioType,PlaybackStartedAt,PlaybackEndedAt,PlayedToEnd'),
       VanColumnName = CONCAT(VanColumnName, ',AudioType,date_format(PlaybackStartedAt,''%Y-%m-%d %H:%i:%s.%f''),date_format(PlaybackEndedAt,''%Y-%m-%d %H:%i:%s.%f''),PlayedToEnd')
 WHERE SchemaName = 'db_identity' AND TableName = 'cm_consent_evidence'
   AND ServerColumnName NOT LIKE '%AudioType%';
