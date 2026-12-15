-- Fleet V8: one row per camp and day, so the Reports page can show how things move over time.
--  * report_camp_day: what Fleet knew about a camp's laptop at the end of that day: whether it
--    reported, its services, what was waiting to sync, and how far behind its versions were.
--  * report_issue_day: per camp, day and issue type: how many were open at the end of the day, and
--    how many opened and were fixed during it.
-- Fleet-API rewrites today's rows every few minutes; a day's rows stop changing when the day ends.
-- Days before the first snapshot are filled once from stored heartbeats and camp_issue, where they
-- can be; a NULL column means "not known for that day".
-- day is the India date. All DATETIME columns are UTC. Rows are never pruned (about 180 camps).

USE db_fleet;

CREATE TABLE IF NOT EXISTS report_camp_day (
    day                     DATE         NOT NULL,
    van_id                  INT          NOT NULL,                 -- db_iemr.m_van.VanID
    state_id                INT          NOT NULL DEFAULT 0,       -- the camp's state that day
    device_id               CHAR(36)     NULL,                     -- NULL: no laptop enrolled
    reported                TINYINT(1)   NULL,                     -- sent a heartbeat that day
    last_seen_at            DATETIME     NULL,
    services_up             SMALLINT     NULL,
    services_total          SMALLINT     NULL,
    sync_pending            INT          NULL,                     -- rows waiting; NULL: laptop reports no sync counts
    sync_failed             INT          NULL,
    sync_oldest_pending_at  DATETIME     NULL,
    docs_pending            INT          NULL,                     -- report files waiting
    docs_failed             INT          NULL,
    waiting                 JSON         NULL,                     -- {patients, visits, xray, truenat, prescriptions, files, other}
    apps_behind             SMALLINT     NULL,                     -- apps older than the published build
    console_behind          TINYINT(1)   NULL,
    tablets                 SMALLINT     NULL,
    tablets_behind          SMALLINT     NULL,
    updated_at              DATETIME     NOT NULL,
    PRIMARY KEY (day, van_id),
    KEY ix_report_camp_van (van_id, day)
);

CREATE TABLE IF NOT EXISTS report_issue_day (
    day          DATE         NOT NULL,
    van_id       INT          NOT NULL,
    code         VARCHAR(64)  NOT NULL,                            -- camp_issue.code
    state_id     INT          NOT NULL DEFAULT 0,
    severity     VARCHAR(16)  NOT NULL,                            -- worst of the day's issues of this type
    owner        VARCHAR(16)  NOT NULL,                            -- FIELD | TECH | ADMIN | NONE
    open_count   INT          NOT NULL DEFAULT 0,                  -- open at the end of the day
    acked_count  INT          NOT NULL DEFAULT 0,                  -- of those, acknowledged or snoozed
    opened       INT          NOT NULL DEFAULT 0,                  -- first seen during the day
    fixed        INT          NOT NULL DEFAULT 0,                  -- resolved during the day
    PRIMARY KEY (day, van_id, code),
    KEY ix_report_issue_van (van_id, day)
);
