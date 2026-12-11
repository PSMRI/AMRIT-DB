-- Fleet V7: Fleet's own user accounts and the emails it sends.
--  * fleet_user: a person who signs in to Fleet with email and password. role decides what they may
--    do; all_states or fleet_user_state decides which camps they see. The AMRIT SuperAdmin login and
--    the shared viewer link need no row here.
--  * fleet_user_token: single-use links sent by email (invitation, password reset). Only the SHA-256
--    of the token is stored.
--  * fleet_session: signed-in browsers. Only the SHA-256 of the cookie value is stored.
--  * email_log: every email Fleet tried to send. One daily email per user and day (unique key).
-- All DATETIME columns are UTC; digest_date is the India date the daily email is for.

USE db_fleet;

CREATE TABLE IF NOT EXISTS fleet_user (
    id                      BIGINT       AUTO_INCREMENT PRIMARY KEY,
    email                   VARCHAR(190) NOT NULL,                 -- lower case; the sign-in name
    name                    VARCHAR(120) NOT NULL,
    role                    ENUM('admin','manager','state_lead','viewer') NOT NULL,
    all_states              TINYINT(1)   NOT NULL DEFAULT 0,       -- 1: every state; 0: fleet_user_state
    password_hash           VARCHAR(100) NULL,                     -- bcrypt; NULL until the invitation is used
    status                  ENUM('invited','active','disabled') NOT NULL DEFAULT 'invited',
    digest_enabled          TINYINT(1)   NOT NULL DEFAULT 1,       -- gets the daily email
    digest_only_when_action TINYINT(1)   NOT NULL DEFAULT 0,       -- 1: no email on a day with nothing to do
    last_login_at           DATETIME     NULL,
    created_at              DATETIME     NOT NULL,
    created_by              VARCHAR(190) NULL,
    updated_at              DATETIME     NOT NULL,
    updated_by              VARCHAR(190) NULL,
    UNIQUE KEY uk_fleet_user_email (email)
);

CREATE TABLE IF NOT EXISTS fleet_user_state (
    user_id                 BIGINT       NOT NULL,
    state_id                INT          NOT NULL,                 -- db_iemr.m_state.StateID
    PRIMARY KEY (user_id, state_id),
    CONSTRAINT fk_userstate_user FOREIGN KEY (user_id) REFERENCES fleet_user(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS fleet_user_token (
    id                      BIGINT       AUTO_INCREMENT PRIMARY KEY,
    user_id                 BIGINT       NOT NULL,
    purpose                 ENUM('invite','reset') NOT NULL,
    token_hash              CHAR(64)     NOT NULL,
    created_at              DATETIME     NOT NULL,
    expires_at              DATETIME     NOT NULL,
    used_at                 DATETIME     NULL,
    UNIQUE KEY uk_usertoken_hash (token_hash),
    KEY ix_usertoken_user (user_id),
    CONSTRAINT fk_usertoken_user FOREIGN KEY (user_id) REFERENCES fleet_user(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS fleet_session (
    token_hash              CHAR(64)     PRIMARY KEY,
    user_id                 BIGINT       NOT NULL,
    created_at              DATETIME     NOT NULL,
    last_used_at            DATETIME     NOT NULL,
    expires_at              DATETIME     NOT NULL,
    ip                      VARCHAR(45)  NULL,
    KEY ix_session_user (user_id),
    KEY ix_session_expires (expires_at),
    CONSTRAINT fk_session_user FOREIGN KEY (user_id) REFERENCES fleet_user(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS email_log (
    id                      BIGINT       AUTO_INCREMENT PRIMARY KEY,
    kind                    ENUM('digest','invite','reset','test') NOT NULL,
    digest_date             DATE         NULL,                     -- digest only
    user_id                 BIGINT       NULL,
    to_email                VARCHAR(190) NOT NULL,
    subject                 VARCHAR(255) NULL,
    status                  ENUM('pending','sent','failed','skipped') NOT NULL DEFAULT 'pending',
    attempts                INT          NOT NULL DEFAULT 0,
    provider_id             VARCHAR(64)  NULL,                     -- the mail provider's id for the message
    error                   VARCHAR(500) NULL,
    created_at              DATETIME     NOT NULL,
    sent_at                 DATETIME     NULL,
    UNIQUE KEY uk_emaillog_digest (kind, digest_date, user_id),    -- NULL digest_date: no limit
    KEY ix_emaillog_created (created_at),
    CONSTRAINT fk_emaillog_user FOREIGN KEY (user_id) REFERENCES fleet_user(id) ON DELETE SET NULL
);
