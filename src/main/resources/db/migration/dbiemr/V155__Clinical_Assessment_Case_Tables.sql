USE db_iemr;

CREATE TABLE IF NOT EXISTS t_clinical_assessment_case (
    CaseID BIGINT AUTO_INCREMENT PRIMARY KEY,
    BenRegID BIGINT NOT NULL,
    BeneficiaryID BIGINT NULL COMMENT 'AMRIT ID shown on the card',
    VanID INT NOT NULL COMMENT 'camp the case is routed by; never changes',
    ProviderServiceMapID INT NULL COMMENT 'Stop TB service line of the records',

    ReasonAbnormalCxr BIT(1) NOT NULL DEFAULT b'0' COMMENT 'reason A',
    ReasonNoCxrHighRisk BIT(1) NOT NULL DEFAULT b'0' COMMENT 'reason B',
    ReasonChild BIT(1) NOT NULL DEFAULT b'0' COMMENT 'reason C',
    ReasonAiInvalidCxr BIT(1) NOT NULL DEFAULT b'0' COMMENT 'reason D: the X-ray AI result is "AI Invalid Result"',

    XrayState VARCHAR(20) NULL COMMENT 'ABNORMAL, NORMAL, INVALID, NOT_DONE, PENDING (last evaluation)',
    NaatState VARCHAR(20) NULL COMMENT 'POSITIVE, NEGATIVE, NOT_DONE, PENDING (last evaluation)',
    Symptomatic BIT(1) NULL,
    IsPregnant BIT(1) NOT NULL DEFAULT b'0' COMMENT 'latest TB screening has the key population answer PREGNANCY',
    LatestScreeningID BIGINT NULL COMMENT 'central tb_screening.id; not valid on the camp copy',
    LatestDiagnosticsID BIGINT NULL COMMENT 'central tb_stoptb_diagnostics.id; not valid on the camp copy',
    EvidenceUpdatedAt DATETIME NULL COMMENT 'newest test/screening time used',

    Status VARCHAR(20) NOT NULL COMMENT 'PENDING_INITIAL, PENDING_RE_REVIEW, IN_REVIEW, COMPLETED, WITHDRAWN',
    StatusBeforeReview VARCHAR(20) NULL COMMENT 'while IN_REVIEW: PENDING_INITIAL or PENDING_RE_REVIEW, restored on lock expiry',
    DateListed DATETIME NOT NULL,
    ReReviewSince DATETIME NULL,
    NewEvidenceAt DATETIME NULL COMMENT 'new result after the last submitted assessment',
    CompletedDate DATETIME NULL,
    Outcome VARCHAR(60) NULL COMMENT 'outcome of the last submitted assessment',
    WithdrawnReason VARCHAR(100) NULL,

    LockedBy INT NULL COMMENT 'm_user.UserID of the doctor reviewing; set only while IN_REVIEW',
    LockedAt DATETIME NULL COMMENT 'start of review or last draft save',

    Deleted BIT(1) NOT NULL DEFAULT b'0',
    CreatedBy VARCHAR(50) NOT NULL,
    CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ModifiedBy VARCHAR(50) NULL,
    LastModDate DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    DownSynced CHAR(1) NOT NULL DEFAULT 'N' COMMENT 'N never sent / P delivered / U update pending / F conflict',
    DownSyncDate DATETIME NULL COMMENT 'when last delivered to a van',
    DownSyncFailureReason VARCHAR(255) NULL COMMENT 'CONFLICT, or the failure detail',
    VanSerialNo BIGINT NULL COMMENT 'ID of this row on the camp; written by the down-sync acknowledgement',
    CentralID BIGINT NULL COMMENT 'camp copy only: ID of this row on central',
    Processed CHAR(1) NOT NULL DEFAULT 'P' COMMENT 'up-sync flag; always P, these rows are never uploaded',
    SyncFailureReason VARCHAR(255) NULL,
    LastDownSyncDate DATETIME NULL COMMENT 'camp copy only: when this row was last received from central',

    KEY idx_cac_van_status (VanID, Status, DateListed),
    KEY idx_cac_ben_status (BenRegID, Status),
    KEY idx_cac_locked (LockedBy),
    KEY idx_downsync_t_clinical_assessment_case (VanID, DownSynced),
    KEY idx_downsync_centralid_t_clinical_assessment_case (CentralID, VanID)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS t_clinical_assessment (
    AssessmentID BIGINT AUTO_INCREMENT PRIMARY KEY,
    CaseID BIGINT NOT NULL,
    BenRegID BIGINT NOT NULL,
    VanID INT NOT NULL COMMENT 'copied from the case, for down-sync',
    VisitNo INT NOT NULL COMMENT '1 for the first submitted assessment of the case, then 2, 3...',
    VisitCode BIGINT NULL COMMENT 'camp visit assessed: visitCode of the beneficiary API; required on every save',
    IsDraft BIT(1) NOT NULL DEFAULT b'1',

    AssessmentDate DATE NOT NULL,
    DoctorUserID INT NOT NULL,
    DoctorName VARCHAR(150) NOT NULL COMMENT 'copied at submit, for sign-off',
    SpecialistType VARCHAR(30) NOT NULL COMMENT 'copied from m_user.SpecialistType at submit',

    CxrAvailable BIT(1) NOT NULL COMMENT 'b0 shows "CXR not available"',
    CxrQualityAdequate BIT(1) NULL COMMENT 'null when no CXR',
    XrayExternalOrderID VARCHAR(100) NULL COMMENT 'tb_diagnostic_order.external_order_id of the chest X-ray read; its result holds the doctor''s reading (adequate CXR only)',
    CxrInterpretation VARCHAR(500) NULL,
    ClinicalNotes VARCHAR(1000) NULL,
    Outcome VARCHAR(60) NULL COMMENT 'NORMAL, SUGGESTIVE_OF_TB, NOT_SUGGESTIVE_OF_TB, INCONCLUSIVE',
    AdviceNaat BIT(1) NOT NULL DEFAULT b'0',
    AdviceRepeatCxr BIT(1) NOT NULL DEFAULT b'0',
    AdviceReferHigherCentre BIT(1) NOT NULL DEFAULT b'0',
    AdviceOtherInvestigations BIT(1) NOT NULL DEFAULT b'0',
    OtherInvestigationDetails VARCHAR(200) NULL,
    Remarks VARCHAR(200) NULL,
    ResultingStatus VARCHAR(20) NULL COMMENT 'case status this submit produced',
    IsPregnant BIT(1) NOT NULL DEFAULT b'0' COMMENT 'copied from the case at submit',
    ReasonAbnormalCxr BIT(1) NOT NULL DEFAULT b'0' COMMENT 'listing reasons of the case at submit (A)',
    ReasonNoCxrHighRisk BIT(1) NOT NULL DEFAULT b'0' COMMENT 'listing reasons of the case at submit (B)',
    ReasonChild BIT(1) NOT NULL DEFAULT b'0' COMMENT 'listing reasons of the case at submit (C)',
    ReasonAiInvalidCxr BIT(1) NOT NULL DEFAULT b'0' COMMENT 'listing reasons of the case at submit (D)',

    SubmittedAt DATETIME NULL,
    Deleted BIT(1) NOT NULL DEFAULT b'0',
    CreatedBy VARCHAR(50) NOT NULL,
    CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ModifiedBy VARCHAR(50) NULL,
    LastModDate DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    DownSynced CHAR(1) NOT NULL DEFAULT 'N' COMMENT 'D draft, never sent / N never sent / P delivered / U update pending / F conflict',
    DownSyncDate DATETIME NULL COMMENT 'when last delivered to a van',
    DownSyncFailureReason VARCHAR(255) NULL COMMENT 'CONFLICT, or the failure detail',
    VanSerialNo BIGINT NULL COMMENT 'ID of this row on the camp; written by the down-sync acknowledgement',
    CentralID BIGINT NULL COMMENT 'camp copy only: ID of this row on central',
    Processed CHAR(1) NOT NULL DEFAULT 'P' COMMENT 'up-sync flag; always P, these rows are never uploaded',
    SyncFailureReason VARCHAR(255) NULL,
    LastDownSyncDate DATETIME NULL COMMENT 'camp copy only: when this row was last received from central',

    KEY idx_ca_case (CaseID, IsDraft, VisitNo),
    KEY idx_ca_visit (VisitCode),
    KEY idx_downsync_t_clinical_assessment (VanID, DownSynced),
    KEY idx_downsync_centralid_t_clinical_assessment (CentralID, VanID)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS t_clinical_assessment_retest_request (
    RetestRequestID BIGINT AUTO_INCREMENT PRIMARY KEY,
    CaseID BIGINT NOT NULL,
    AssessmentID BIGINT NOT NULL COMMENT 'the assessment that asked for it',
    BenRegID BIGINT NOT NULL,
    VanID INT NOT NULL COMMENT 'camp that must redo the test; down-sync filter',
    TestType VARCHAR(20) NOT NULL COMMENT 'XRAY or NAAT',
    Reason VARCHAR(200) NULL COMMENT 'e.g. "Quality of CXR is inadequate and needs to get CXR done again"',
    Status VARCHAR(20) NOT NULL COMMENT 'REQUESTED, ORDERED, DONE, CANCELLED',
    RequestedAt DATETIME NOT NULL,
    OrderID VARCHAR(100) NULL COMMENT 'tb_diagnostic_order.external_order_id of the retest; filled on central by the listing job from the first order of this test placed after RequestedAt',
    OrderedAt DATETIME NULL COMMENT 'created date of that order; filled with OrderID',
    DoneAt DATETIME NULL COMMENT 'set by the listing job when the result arrives (by OrderID, else newer than RequestedAt)',

    Deleted BIT(1) NOT NULL DEFAULT b'0',
    CreatedBy VARCHAR(50) NOT NULL,
    CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ModifiedBy VARCHAR(50) NULL,
    LastModDate DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    DownSynced CHAR(1) NOT NULL DEFAULT 'N' COMMENT 'N never sent / P delivered / U update pending / F conflict',
    DownSyncDate DATETIME NULL COMMENT 'when last delivered to a van',
    DownSyncFailureReason VARCHAR(255) NULL COMMENT 'CONFLICT, or the failure detail',
    VanSerialNo BIGINT NULL COMMENT 'ID of this row on the camp; written by the down-sync acknowledgement',
    CentralID BIGINT NULL COMMENT 'camp copy only: ID of this row on central',
    Processed CHAR(1) NOT NULL DEFAULT 'P' COMMENT 'up-sync flag; always P, these rows are never uploaded',
    SyncFailureReason VARCHAR(255) NULL,
    LastDownSyncDate DATETIME NULL COMMENT 'camp copy only: when this row was last received from central',

    KEY idx_crr_case (CaseID),
    KEY idx_crr_van_status (VanID, Status),
    KEY idx_crr_order (OrderID),
    KEY idx_downsync_t_clinical_assessment_retest_request (VanID, DownSynced),
    KEY idx_downsync_centralid_t_clinical_assessment_retest_request (CentralID, VanID)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS t_clinical_assessment_job_state (
    JobName VARCHAR(50) PRIMARY KEY,
    LastRunStartedAt DATETIME NULL,
    LastRunFinishedAt DATETIME NULL,
    Watermark DATETIME NULL COMMENT 'changes up to this time are processed',
    LastRunListed INT NULL,
    LastRunUpdated INT NULL,
    LastRunWithdrawn INT NULL,
    LastError VARCHAR(2000) NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

INSERT INTO db_iemr.m_downsynctabledetail
    (DownSyncTableDetailID, SchemaName, TableName, VanAutoIncColumnName, TableType, SyncOrder, IsActive,
     FkColumnMapping, PreserveCentralPK)
VALUES
    (93, 'db_iemr', 't_clinical_assessment_case', 'CaseID', 'TRANSACTIONAL', 93, b'1', NULL, b'0'),
    (94, 'db_iemr', 't_clinical_assessment', 'AssessmentID', 'TRANSACTIONAL', 94, b'1',
        'CaseID:db_iemr.t_clinical_assessment_case', b'0'),
    (95, 'db_iemr', 't_clinical_assessment_retest_request', 'RetestRequestID', 'TRANSACTIONAL', 95, b'1',
        'CaseID:db_iemr.t_clinical_assessment_case;AssessmentID:db_iemr.t_clinical_assessment', b'0')
ON DUPLICATE KEY UPDATE
    VanAutoIncColumnName = VALUES(VanAutoIncColumnName),
    TableType            = VALUES(TableType),
    SyncOrder            = VALUES(SyncOrder),
    IsActive             = VALUES(IsActive),
    FkColumnMapping      = VALUES(FkColumnMapping),
    PreserveCentralPK    = VALUES(PreserveCentralPK);

CREATE TABLE IF NOT EXISTS t_clinical_assessment_annotation_version (
    AnnotationVersionID BIGINT AUTO_INCREMENT PRIMARY KEY,
    AssessmentID BIGINT NOT NULL COMMENT 't_clinical_assessment the markings belong to (draft or submitted; FR-47)',
    DocumentID BIGINT NOT NULL COMMENT 'the X-ray image: tb_diagnostic_document.id (imageID in the API)',
    VersionNo INT NULL COMMENT '1, 2, 3 ... per image, given on submit; NULL while the assessment is a draft',
    BeneficiaryID BIGINT NOT NULL COMMENT 'AMRIT ID of the image owner',
    CaseID BIGINT NOT NULL COMMENT 'case of the assessment',
    StudyInstanceUID VARCHAR(64) NULL COMMENT 'DICOM study of the image, as sent by the viewer',
    SopInstanceUID VARCHAR(64) NULL COMMENT 'DICOM instance of the image, as sent by the viewer',
    Note VARCHAR(200) NULL COMMENT 'optional note of this set (FR-42)',
    AnnotationCount INT NOT NULL DEFAULT 0,
    DoctorUserID INT NOT NULL COMMENT 'doctor who saved it last (draft) or submitted it',
    DoctorName VARCHAR(150) NULL COMMENT 'name at the time of saving',
    LastSavedAt DATETIME NOT NULL COMMENT 'last draft save, or the submit time',
    Deleted BIT(1) NOT NULL DEFAULT b'0',
    CreatedBy VARCHAR(50) NOT NULL,
    CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ModifiedBy VARCHAR(50) NULL,
    LastModDate DATETIME NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_annotation_version_assessment (AssessmentID, DocumentID),
    UNIQUE KEY uk_annotation_version_document (DocumentID, VersionNo),
    KEY idx_annotation_version_case (CaseID),
    KEY idx_annotation_version_beneficiary (BeneficiaryID)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS t_clinical_assessment_annotation (
    AnnotationID BIGINT AUTO_INCREMENT PRIMARY KEY,
    AnnotationVersionID BIGINT NOT NULL COMMENT 't_clinical_assessment_annotation_version',
    SortOrder INT NOT NULL COMMENT 'position in the list sent',
    ClientAnnotationID VARCHAR(100) NOT NULL COMMENT 'the viewer''s id, e.g. a-1732957123456',
    Tool VARCHAR(50) NOT NULL COMMENT 'viewer tool, e.g. RectangleROI, ArrowAnnotate, EllipticalROI, Length, Angle',
    Comment VARCHAR(500) NULL,
    Shape JSON NOT NULL COMMENT 'the viewer''s shape object as sent (annotationUID, metadata, data)',
    AuthorUserID INT NOT NULL COMMENT 'doctor who drew or last changed this marking; kept while it is unchanged',
    AuthorName VARCHAR(150) NULL COMMENT 'that doctor''s name at the time',
    UpdatedAt DATETIME NOT NULL COMMENT 'when this marking was drawn or last changed',
    CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_annotation_version (AnnotationVersionID, SortOrder)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
