USE db_identity;

-- Consent Manager (DPDPA): consent for every service line, not only MMU (Consent-API feature 013,
-- specs/013-service-line-consent). HWC, TM, MMU and FLW share one default (central) notice per context; a project
-- that needs its own wording publishes its own notice from the Admin "Consent message" tab.
--
-- 1. Purpose P-TELE "Teleconsultation" (proposal T1): a doctor at another centre may see the record and advise only
--    when the patient grants it. Optional, withdrawable, valid 365 days. A TM project adds it to its own notice from
--    the Admin tab (the draft's purposeCodes); it is not added to the central notices, so no other patient is asked.
-- 2. A new version of each central notice (REGISTRATION and REVISIT) whose latest published version still says
--    "Mobile Medical Unit": the same purposes, grievance contact and text, with the MMU wording made neutral in the
--    notice body, the withdrawal section and the helpline script (English, Hindi and Assamese). It is not material
--    (no new purpose or recipient), so nobody is asked to consent again. The old version stays published, so vans and
--    phones that still show it offline can sync their consents; the consent screen always shows the newest version.
--    The audio file is not copied (it speaks the MMU wording): record a new one and set audio_ref.
--
-- Nothing is changed when the central notices are already neutral or do not exist (they are created by
-- db/consent_demo/01_consent_demo_seed.sql or by hand), so the script can run on any database.
-- The Hindi and Assamese wording must be checked by native speakers before production, as for the rest of the notice.

-- =============================================================================================
-- 1. Purpose P-TELE
-- =============================================================================================
INSERT INTO cm_purpose (purpose_code, version, name, description, legal_basis, is_mandatory, is_withdrawable,
  validity_days, is_active, CreatedBy)
SELECT 'P-TELE', 1, 'Teleconsultation',
  'Let a doctor at another centre see your health record and advise on your care by video or phone call',
  'DPDP Act 2023 s.6 - consent', b'0', b'1', 365, b'1', 'consent-service-lines'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM cm_purpose x WHERE x.purpose_code = 'P-TELE' AND x.version = 1);

-- =============================================================================================
-- 2. Service-neutral central notices
-- =============================================================================================
DROP TEMPORARY TABLE IF EXISTS tmp_cm_neutral;
CREATE TEMPORARY TABLE tmp_cm_neutral (
  src_id      BIGINT      NOT NULL PRIMARY KEY,
  notice_code VARCHAR(50) NOT NULL,
  new_version INT         NOT NULL,
  new_id      BIGINT      NULL
);

-- The latest published central version of each context, when any of its texts still names the Mobile Medical Unit.
INSERT INTO tmp_cm_neutral (src_id, notice_code, new_version)
SELECT n.notice_version_id, n.notice_code,
  (SELECT MAX(v.version_no) FROM cm_notice v WHERE v.notice_code = n.notice_code) + 1
FROM cm_notice n
WHERE n.project_id IS NULL AND n.status = 'PUBLISHED' AND n.Deleted = b'0'
  AND n.version_no = (SELECT MAX(l.version_no) FROM cm_notice l
                      WHERE l.project_id IS NULL AND l.context = n.context AND l.status = 'PUBLISHED'
                        AND l.Deleted = b'0')
  AND EXISTS (SELECT 1 FROM cm_notice_translation t
              WHERE t.notice_version_id = n.notice_version_id AND t.Deleted = b'0'
                AND CONCAT_WS(' ', t.body, t.withdrawal_info, t.helpline_script)
                    REGEXP 'Mobile Medical Unit|मोबाइल मेडिकल यूनिट|ম’বাইল মেডিকেল ইউনিট');

-- The new version: same code (the versions of a notice share it), next number, not material, published now.
INSERT INTO cm_notice (notice_code, version_no, context, is_material, status, approved_by, published_at, project_id,
  grievance_officer_name, grievance_phone, grievance_email, grievance_address, grievance_office_hours, CreatedBy)
SELECT s.notice_code, m.new_version, s.context, b'0', 'PUBLISHED', s.approved_by, UTC_TIMESTAMP(3), NULL,
  s.grievance_officer_name, s.grievance_phone, s.grievance_email, s.grievance_address, s.grievance_office_hours,
  'consent-service-lines'
FROM tmp_cm_neutral m
JOIN cm_notice s ON s.notice_version_id = m.src_id;

-- Joined through the source row so notice_code is compared cm_notice to cm_notice: the temporary table takes the
-- database's default collation, which can differ from the table's (utf8mb4_0900_ai_ci vs utf8mb4_unicode_ci).
UPDATE tmp_cm_neutral m
JOIN cm_notice s ON s.notice_version_id = m.src_id
JOIN cm_notice n ON n.notice_code = s.notice_code AND n.version_no = m.new_version
SET m.new_id = n.notice_version_id;

-- The same purposes, in the same order.
INSERT INTO cm_notice_purpose (notice_version_id, purpose_code, display_rank, CreatedBy)
SELECT m.new_id, p.purpose_code, p.display_rank, 'consent-service-lines'
FROM tmp_cm_neutral m
JOIN cm_notice_purpose p ON p.notice_version_id = m.src_id AND p.Deleted = b'0';

-- The same translations with the MMU wording replaced. The withdrawal phrases go first (they are the longer ones).
INSERT INTO cm_notice_translation (notice_version_id, language_code, language_name, body, data_items, retention,
  recipients, withdrawal_info, grievance_info, text_hash, audio_ref, helpline_script, declaration,
  representative_declaration, machine_translated, source_version, CreatedBy)
SELECT m.new_id, t.language_code, t.language_name,
  REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(t.body,
    'at the Mobile Medical Unit or by calling the helpline',
    'with your health worker, where you receive care, or by calling the helpline'),
    'मोबाइल मेडिकल यूनिट पर या हेल्पलाइन पर कॉल करके',
    'अपने स्वास्थ्य कर्मी के पास, जहाँ आपका इलाज होता है वहाँ, या हेल्पलाइन पर कॉल करके'),
    'ম’বাইল মেডিকেল ইউনিটত বা হেল্পলাইনত ফোন কৰি',
    'আপোনাৰ স্বাস্থ্য কৰ্মীৰ ওচৰত, য’ত চিকিৎসা লয় তাত, বা হেল্পলাইনত ফোন কৰি'),
    'through the Mobile Medical Unit', 'through our health services'),
    'मोबाइल मेडिकल यूनिट के माध्यम से', 'हमारी स्वास्थ्य सेवाओं के माध्यम से'),
    'ম’বাইল মেডিকেল ইউনিটৰ জৰিয়তে', 'আমাৰ স্বাস্থ্য সেৱাৰ জৰিয়তে'),
  t.data_items, t.retention, t.recipients,
  REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(t.withdrawal_info,
    'at the Mobile Medical Unit or by calling the helpline',
    'with your health worker, where you receive care, or by calling the helpline'),
    'मोबाइल मेडिकल यूनिट पर या हेल्पलाइन पर कॉल करके',
    'अपने स्वास्थ्य कर्मी के पास, जहाँ आपका इलाज होता है वहाँ, या हेल्पलाइन पर कॉल करके'),
    'ম’বাইল মেডিকেল ইউনিটত বা হেল্পলাইনত ফোন কৰি',
    'আপোনাৰ স্বাস্থ্য কৰ্মীৰ ওচৰত, য’ত চিকিৎসা লয় তাত, বা হেল্পলাইনত ফোন কৰি'),
    'through the Mobile Medical Unit', 'through our health services'),
    'मोबाइल मेडिकल यूनिट के माध्यम से', 'हमारी स्वास्थ्य सेवाओं के माध्यम से'),
    'ম’বাইল মেডিকেল ইউনিটৰ জৰিয়তে', 'আমাৰ স্বাস্থ্য সেৱাৰ জৰিয়তে'),
  t.grievance_info, '', NULL,
  REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(t.helpline_script,
    'at the Mobile Medical Unit or by calling the helpline',
    'with your health worker, where you receive care, or by calling the helpline'),
    'मोबाइल मेडिकल यूनिट पर या हेल्पलाइन पर कॉल करके',
    'अपने स्वास्थ्य कर्मी के पास, जहाँ आपका इलाज होता है वहाँ, या हेल्पलाइन पर कॉल करके'),
    'ম’বাইল মেডিকেল ইউনিটত বা হেল্পলাইনত ফোন কৰি',
    'আপোনাৰ স্বাস্থ্য কৰ্মীৰ ওচৰত, য’ত চিকিৎসা লয় তাত, বা হেল্পলাইনত ফোন কৰি'),
    'through the Mobile Medical Unit', 'through our health services'),
    'मोबाइल मेडिकल यूनिट के माध्यम से', 'हमारी स्वास्थ्य सेवाओं के माध्यम से'),
    'ম’বাইল মেডিকেল ইউনিটৰ জৰিয়তে', 'আমাৰ স্বাস্থ্য সেৱাৰ জৰিয়তে'),
  t.declaration, t.representative_declaration, t.machine_translated,
  IF(t.machine_translated = b'1', m.new_version, NULL), 'consent-service-lines'
FROM tmp_cm_neutral m
JOIN cm_notice_translation t ON t.notice_version_id = m.src_id AND t.Deleted = b'0';

-- text_hash exactly as Consent-API computes it (SHA-256 of the six text sections joined by a newline).
UPDATE cm_notice_translation t
JOIN tmp_cm_neutral m ON m.new_id = t.notice_version_id
SET t.text_hash = SHA2(CONCAT_WS('\n', t.body, t.data_items, t.retention, t.recipients, t.withdrawal_info,
                                 t.grievance_info), 256);

DROP TEMPORARY TABLE IF EXISTS tmp_cm_neutral;
