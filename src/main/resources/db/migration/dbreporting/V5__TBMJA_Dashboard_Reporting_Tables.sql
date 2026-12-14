USE db_reporting;

-- ==========================================================
-- V5: TBMJA dashboard - db_reporting tables (tbmja_*), filled nightly by TBMJA-API's reporting job
--     (com.iemr.tbmja.reporting.ReportingEtlJob, 2 AM Asia/Kolkata).
--
-- Why: the live dashboard count queries resolve, for every beneficiary on every request, the address row,
-- the village -> PHI -> TU -> district -> state chain, the camp team and the "reached" set. The nightly job
-- does that once and stores the result here, so the dashboard reads plain indexed columns.
--
-- The job fills <table>_new copies (CREATE TABLE ... LIKE <table>) and swaps them in with one RENAME TABLE,
-- so readers never see a half-built table: the tables below are the shape of every copy. The job also
-- creates, by itself, the tables whose columns follow their source table (tbmja_src_<table> master copies
-- and the per-person profile / document / result / form tables), so they are not here.
--
-- Steps:
--   1. Geography, beneficiary, working, job-log, pre-computed and master-copy tables (CREATE TABLE IF NOT EXISTS,
--      in their current shape).
--   2. Columns and indexes added after the first release, each behind an information_schema guard, so a
--      db_reporting set up from TBMJA-API's former sql/db_reporting.sql is brought up to date without
--      losing its data.
--
-- Idempotent: tables use IF NOT EXISTS, every column / index change is guarded.
--
-- The application's MySQL user needs ALL PRIVILEGES on db_reporting (it creates, renames and drops the
-- tbmja_*_new / _old copies each night).
-- ==========================================================

-- ---------------------------------------------------------------- geography

-- One row per live Nikshay village that someone lives in (a live address's PermVillageId) or a camp
-- visited (i_ben_flow_outreach), with the parents the live filter (GeoService.villageIdCond) accepts:
-- facility_id when the village is live; tu_id when the facility is also live; district_id when the TU is
-- also live; state_id when the district is also live. Used to fill tbmja_fact_ben_map's geography columns.
CREATE TABLE IF NOT EXISTS `tbmja_dim_village_up` (
  `village_id`  BIGINT NOT NULL,
  `facility_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `district_id` BIGINT NULL,
  `state_id`    BIGINT NULL,
  PRIMARY KEY (`village_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Programme geography per level (ProgramGeography, app.geography.file): the listed states, districts and
-- TUs, and every live PHI and village under a listed TU; all parents live. level: 0 state, 1 district,
-- 2 tu, 3 facility (PHI), 4 village.
-- Columns below the row's own level are NULL.
CREATE TABLE IF NOT EXISTS `tbmja_dim_geo_level` (
  `id`          BIGINT NOT NULL AUTO_INCREMENT,
  `level`       TINYINT NOT NULL,
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_geo_level_chain` (`level`, `state_id`, `district_id`, `tu_id`, `facility_id`, `village_id`),
  KEY `ix_geo_level_district` (`level`, `district_id`, `tu_id`, `facility_id`, `village_id`),
  KEY `ix_geo_level_tu` (`level`, `tu_id`, `facility_id`, `village_id`),
  KEY `ix_geo_level_facility` (`level`, `facility_id`, `village_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- beneficiaries

-- One row per live i_beneficiarymapping row (BenRegId set) whose own address row is live: the join
-- "mapping mp JOIN address ad ON IdentityKeys.address AND ad.Deleted = 0" done once.
-- gender / dob come from the mapping's details row (IdentityKeys.details, Deleted = 0), NULL if none.
-- Text columns keep the source collation (utf8mb3_general_ci), so grouping and sorting match the live queries.
-- perm_* are the address text columns, team_van_id / team_name the m_van row of mp.VanID (NULL when the
-- van is not in m_van): the registration / household breakdowns group by them.
CREATE TABLE IF NOT EXISTS `tbmja_fact_ben_map` (
  `id`           BIGINT NOT NULL AUTO_INCREMENT,
  `ben_reg_id`   BIGINT NOT NULL,
  `created_date` DATETIME NULL,
  `van_id`       INT NULL,
  `address_id`   BIGINT NOT NULL,
  `village_id`   BIGINT NULL,
  `is_assam`     TINYINT NOT NULL DEFAULT 0,
  `facility_id`  BIGINT NULL,
  `tu_id`        BIGINT NULL,
  `district_id`  BIGINT NULL,
  `state_id`     BIGINT NULL,
  `gender`       VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `dob`          DATETIME NULL,
  `perm_state`        VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_district`     VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_sub_district` VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_village`      VARCHAR(150) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `team_van_id`  INT NULL,
  `team_name`    VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  -- beneficiary list: the details row (names are read from db_identity by this id, one page at a time)
  -- and the list's order, COALESCE(details.CreatedDate, mapping.CreatedDate).
  `details_id`   BIGINT NULL,
  `sort_date`    DATETIME NULL,
  -- beneficiary list names / search and the profile identity block
  `first_name`      VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `middle_name`     VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `last_name`       VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `details_reg_id`  BIGINT NULL,
  `ben_account_id`  BIGINT NULL,
  `is_death`        TINYINT(1) NULL,
  `religion`        VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `community`       VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `occupation`      VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `education`       VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `literacy_status` VARCHAR(30) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `marital_status`  VARCHAR(20) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `nikshay_id`      VARCHAR(255) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_pin_code`   VARCHAR(8) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `preferred_phone` VARCHAR(25) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  PRIMARY KEY (`id`),
  KEY `ix_map_ben` (`ben_reg_id`),
  KEY `ix_map_sort` (`sort_date`, `ben_reg_id`),
  KEY `ix_map_state` (`state_id`, `created_date`),
  KEY `ix_map_district` (`district_id`, `created_date`),
  KEY `ix_map_tu` (`tu_id`, `created_date`),
  KEY `ix_map_facility` (`facility_id`, `created_date`),
  KEY `ix_map_village` (`village_id`, `created_date`),
  KEY `ix_map_created` (`created_date`),
  KEY `ix_map_address` (`address_id`),
  KEY `ix_map_details_reg` (`details_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Which live mappings "own" an address row (IdentityKeys.ownerExists), with the mapping's van and date:
-- the camp team (van) and camp window filters test these rows. Mappings without a VanID are left out,
-- since only van filters read this table.
CREATE TABLE IF NOT EXISTS `tbmja_fact_addr_owner` (
  `id`           BIGINT NOT NULL AUTO_INCREMENT,
  `address_id`   BIGINT NOT NULL,
  `van_id`       INT NOT NULL,
  `created_date` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `ix_owner` (`address_id`, `van_id`, `created_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Per person flags, each "any row of the person" (0 / 1):
--   reached   tb_screening (deleted = 0) or a STOP-TB t_benvisitdetail visit
--   pregnant  t_pregnant_woman_register, rmnch reproductiveStatusId = 1, or a pregnant visit
--   cxr .. drtb  tb_suspected, as TbIndicatorService; tx  tb_confirmed_cases.treatment_start_date set
--   a_cxr, a_tn  tb_suspected is_chest_xray_done = 1 / sputum result filled (dashboard analysis pies)
CREATE TABLE IF NOT EXISTS `tbmja_fact_ben` (
  `ben_reg_id` BIGINT NOT NULL,
  `reached`    TINYINT NOT NULL DEFAULT 0,
  `pregnant`   TINYINT NOT NULL DEFAULT 0,
  `cxr`        TINYINT NOT NULL DEFAULT 0,
  `xpres`      TINYINT NOT NULL DEFAULT 0,
  `tested`     TINYINT NOT NULL DEFAULT 0,
  `pos`        TINYINT NOT NULL DEFAULT 0,
  `rif`        TINYINT NOT NULL DEFAULT 0,
  `drtb`       TINYINT NOT NULL DEFAULT 0,
  `tx`         TINYINT NOT NULL DEFAULT 0,
  `a_cxr`      TINYINT NOT NULL DEFAULT 0,
  `a_tn`       TINYINT NOT NULL DEFAULT 0,
  `sput`       TINYINT NOT NULL DEFAULT 0,
  `naat`       TINYINT NOT NULL DEFAULT 0,
  `cxrd`       TINYINT NOT NULL DEFAULT 0,
  `xabn`       TINYINT NOT NULL DEFAULT 0,
  `sputc`      TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- One row per tb_screening row with deleted = 0 or NULL and ben_reg_id set.
--   del0         deleted = 0 (some live queries drop deleted IS NULL rows)
--   sym_yes      sympotomatic = 'Yes';  asym_yes  asymptomatic = 'Yes';  hist  history_check = 1
--   sym_present  sympotomatic filled and not no / n / 0;  sym_no  sympotomatic is no / n / 0
--   cxr_ref / tn_ref  referred_for_digital_chest_xray = 1 / referred_for_sputum_collection = 1 (matrix)
CREATE TABLE IF NOT EXISTS `tbmja_fact_tb_screen` (
  `id`          BIGINT NOT NULL AUTO_INCREMENT,
  `ben_reg_id`  BIGINT NOT NULL,
  `visit_date`  DATETIME NULL,
  `del0`        TINYINT NOT NULL DEFAULT 0,
  `sym_yes`     TINYINT NOT NULL DEFAULT 0,
  `asym_yes`    TINYINT NOT NULL DEFAULT 0,
  `hist`        TINYINT NOT NULL DEFAULT 0,
  `sym_present` TINYINT NOT NULL DEFAULT 0,
  `sym_no`      TINYINT NOT NULL DEFAULT 0,
  `cxr_ref`     TINYINT NOT NULL DEFAULT 0,
  `tn_ref`      TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `ix_screen_ben` (`ben_reg_id`, `visit_date`),
  KEY `ix_screen_date` (`visit_date`, `ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Households of a person (i_beneficiarydetails_rmnch.houseoldId, live rmnch rows): the household counts.
CREATE TABLE IF NOT EXISTS `tbmja_fact_ben_household` (
  `ben_reg_id`   BIGINT NOT NULL,
  `household_id` BIGINT NOT NULL,
  PRIMARY KEY (`ben_reg_id`, `household_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- job working tables (emptied each run)

CREATE TABLE IF NOT EXISTS `tbmja_stg_addr_van` (
  `van_serial` BIGINT NOT NULL,
  `van_id`     INT NOT NULL,
  `address_id` BIGINT NOT NULL,
  PRIMARY KEY (`van_serial`, `van_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_det_reg` (
  `ben_reg_id` BIGINT NOT NULL,
  `details_id` BIGINT NOT NULL,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_det_van` (
  `van_serial` BIGINT NOT NULL,
  `van_id`     INT NOT NULL,
  `details_id` BIGINT NOT NULL,
  PRIMARY KEY (`van_serial`, `van_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_ben_id` (
  `ben_reg_id` BIGINT NOT NULL,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_reached` (
  `ben_reg_id` BIGINT NOT NULL,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_pregnant` (
  `ben_reg_id` BIGINT NOT NULL,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_suspected` (
  `ben_reg_id` BIGINT NOT NULL,
  `cxr`        TINYINT NOT NULL DEFAULT 0,
  `xpres`      TINYINT NOT NULL DEFAULT 0,
  `tested`     TINYINT NOT NULL DEFAULT 0,
  `pos`        TINYINT NOT NULL DEFAULT 0,
  `rif`        TINYINT NOT NULL DEFAULT 0,
  `drtb`       TINYINT NOT NULL DEFAULT 0,
  `a_cxr`      TINYINT NOT NULL DEFAULT 0,
  `a_tn`       TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_treated` (
  `ben_reg_id` BIGINT NOT NULL,
  `tx`         TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- job log

-- One row per run. The APIs use db_reporting only after a SUCCESS row exists; its started_at is the
-- time the data is "as of" (reportingAsOf in the responses, /api/health).
CREATE TABLE IF NOT EXISTS `tbmja_etl_run_log` (
  `id`          BIGINT NOT NULL AUTO_INCREMENT,
  `trigger_type` VARCHAR(20) NOT NULL,
  `status`      VARCHAR(10) NOT NULL,
  `host`        VARCHAR(120) NULL,
  `started_at`  DATETIME(3) NOT NULL,
  `finished_at` DATETIME(3) NULL,
  `duration_ms` BIGINT NULL,
  `row_counts`  TEXT NULL,
  `error`       TEXT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_run_status` (`status`, `started_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- pre-computed (lowest level)

-- Camps (CampService.campSql) at the lowest level: one row per van + Nikshay village + visit day + the
-- person's previous visit day at that camp (NULL for a first visit), with how many people. Any camp over
-- any date range [from, to] is then summed from this table: days = distinct day, first/last = MIN/MAX(day),
-- people = SUM(people) of rows with prev_day NULL or before from (each person once, on their first day in the
-- range). Visits without a person mark the day with people 0. The job also creates this table when missing.
CREATE TABLE IF NOT EXISTS `tbmja_agg_camp_day` (
  `van_id`      INT NOT NULL,
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NOT NULL,
  `day`         DATE NULL,
  `prev_day`    DATE NULL,
  `people`      INT NOT NULL,
  `synced_at`   DATETIME NULL,
  KEY `ix_camp_day_day` (`day`),
  KEY `ix_camp_day_state` (`state_id`, `day`),
  KEY `ix_camp_day_district` (`district_id`, `day`),
  KEY `ix_camp_day_tu` (`tu_id`, `day`),
  KEY `ix_camp_day_facility` (`facility_id`, `day`),
  KEY `ix_camp_day_village` (`village_id`, `day`),
  KEY `ix_camp_day_van` (`van_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Counts pre-computed at the lowest level (the job also creates these tables when missing). Who counts is
-- exactly Reporting.mapWhere's: one row per person (tbmja_fact_ben_map), Assam left out, area by the resolved
-- ids, team by the person's address-owner vans. A request with a camp-window limit keeps the per-person query.

-- The vans of each distinct set of address-owner vans (tbmja_fact_addr_owner). vanset_id 0 = no owner van.
-- A team filter is "the van set holds the team's van": EXISTS on this table.
CREATE TABLE IF NOT EXISTS `tbmja_dim_vanset` (
  `vanset_id` INT NOT NULL,
  `van_id`    INT NOT NULL,
  PRIMARY KEY (`vanset_id`, `van_id`),
  KEY `ix_vanset_van` (`van_id`, `vanset_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Registered people per area, van set, registration day (DATE(created_date)), address names, team, sex
-- (M / F / T / U as the gender's first letter) and screened (tbmja_fact_ben.reached). Coverage counts, the
-- registrations card, the beneficiary summary by sex and the beneficiary list total are SUM(people).
CREATE TABLE IF NOT EXISTS `tbmja_agg_reg_day` (
  `state_id`          BIGINT NULL,
  `district_id`       BIGINT NULL,
  `tu_id`             BIGINT NULL,
  `facility_id`       BIGINT NULL,
  `village_id`        BIGINT NULL,
  `vanset_id`         INT NOT NULL,
  `day`               DATE NULL,
  `perm_state`        VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_district`     VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_sub_district` VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `team_van_id`       INT NULL,
  `team_name`         VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `sex`               CHAR(1) NOT NULL,
  `reached`           TINYINT NOT NULL,
  `people`            INT NOT NULL,
  KEY `ix_reg_day_day` (`day`),
  KEY `ix_reg_day_state` (`state_id`, `day`),
  KEY `ix_reg_day_district` (`district_id`, `day`),
  KEY `ix_reg_day_tu` (`tu_id`, `day`),
  KEY `ix_reg_day_facility` (`facility_id`, `day`),
  KEY `ix_reg_day_village` (`village_id`, `day`),
  KEY `ix_reg_day_vanset` (`vanset_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Screened people (TB indicators and outcome tiles): per area, van set and the person's flags (tbmja_fact_ben),
-- one row per kind of screening day (0 any, 1 sympotomatic = Yes, 2 asymptomatic = Yes, 3 history_check,
-- 4 either answer Yes), day, the person's previous day of that kind (prev_day) and whether it is their first
-- (first, NULL days first). People with a day of a kind in [from, to] = SUM(people) of rows with day in the
-- range and prev_day NULL or before from; with no dates, rows with first = 1.
CREATE TABLE IF NOT EXISTS `tbmja_agg_screen_day` (
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NULL,
  `vanset_id`   INT NOT NULL,
  `cxr`         TINYINT NOT NULL,
  `xpres`       TINYINT NOT NULL,
  `tested`      TINYINT NOT NULL,
  `pos`         TINYINT NOT NULL,
  `rif`         TINYINT NOT NULL,
  `drtb`        TINYINT NOT NULL,
  `tx`          TINYINT NOT NULL,
  `sput`        TINYINT NOT NULL DEFAULT 0,
  `naat`        TINYINT NOT NULL DEFAULT 0,
  `cxrd`        TINYINT NOT NULL DEFAULT 0,
  `kind`        TINYINT NOT NULL,
  `day`         DATE NULL,
  `prev_day`    DATE NULL,
  `first`       TINYINT NOT NULL,
  `people`      INT NOT NULL,
  KEY `ix_screen_day_day` (`day`),
  KEY `ix_screen_day_state` (`state_id`, `day`),
  KEY `ix_screen_day_district` (`district_id`, `day`),
  KEY `ix_screen_day_tu` (`tu_id`, `day`),
  KEY `ix_screen_day_facility` (`facility_id`, `day`),
  KEY `ix_screen_day_village` (`village_id`, `day`),
  KEY `ix_screen_day_vanset` (`vanset_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- The geo list's "screened" column (CoverageService.screenedByRow): people with sympotomatic or asymptomatic =
-- 'Yes' per address village and the mapping's own van (its team filter), first day in the period as above.
CREATE TABLE IF NOT EXISTS `tbmja_agg_screened_village` (
  `village_id` BIGINT NOT NULL,
  `van_id`     INT NULL,
  `day`        DATE NULL,
  `prev_day`   DATE NULL,
  `first`      TINYINT NOT NULL,
  `people`     INT NOT NULL,
  KEY `ix_screened_village` (`village_id`, `day`),
  KEY `ix_screened_village_day` (`day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Screened matrix (TbScreeningService.matrixCounts, the village summary's screened breakdown): one row per area,
-- van set, person (sex, pregnant woman, X-ray / Truenat done) and screening day, previous day and first flag as in
-- tbmja_agg_screen_day. A person counts on their first day in the period and is aged on it (age_band: 0 under 1,
-- 1 1-5, 2 6-15, 3 16-30, 4 31-60, 5 over 60, 9 no birth date). The period's symptom answer / X-ray referral /
-- sputum referral is the person's next such day from that day (sym_next, cxr_next, tn_next): in the period when it
-- is on or before to. With no dates the f_ columns (first row only) hold the whole history: age at the first dated
-- visit, and any symptom answer / referral at all. The matrix's bases follow the sheet: X-ray base = screened (1.0,
-- sym_next / f_sym); Truenat base = presumptive TB (1.2): sympotomatic 'Yes' in the period (sympt_next / f_sympt)
-- or a presumptive chest X-ray (xpres). cxr_next / tn_next (referrals) are no longer read by the matrix.
CREATE TABLE IF NOT EXISTS `tbmja_agg_matrix_day` (
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NULL,
  `vanset_id`   INT NOT NULL,
  `sex`        CHAR(1) NOT NULL,
  `preg`       TINYINT NOT NULL,
  `cxr`        TINYINT NOT NULL,
  `tested`     TINYINT NOT NULL,
  `day`        DATE NULL,
  `prev_day`   DATE NULL,
  `first`      TINYINT NOT NULL,
  `age_band`   TINYINT NOT NULL,
  `sym_next`   DATE NULL,
  `cxr_next`   DATE NULL,
  `tn_next`    DATE NULL,
  `f_age_band` TINYINT NOT NULL,
  `f_sym`      TINYINT NOT NULL,
  `f_cxr`      TINYINT NOT NULL,
  `f_tn`       TINYINT NOT NULL,
  `xpres`      TINYINT NOT NULL DEFAULT 0,
  `sympt_next` DATE NULL,
  `f_sympt`    TINYINT NOT NULL DEFAULT 0,
  `people`     INT NOT NULL,
  KEY `ix_matrix_day_day` (`day`),
  KEY `ix_matrix_day_state` (`state_id`, `day`),
  KEY `ix_matrix_day_district` (`district_id`, `day`),
  KEY `ix_matrix_day_tu` (`tu_id`, `day`),
  KEY `ix_matrix_day_facility` (`facility_id`, `day`),
  KEY `ix_matrix_day_village` (`village_id`, `day`),
  KEY `ix_matrix_day_vanset` (`vanset_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Unscreened (TbScreeningService.unscreenedPopulation, analysis coverage pie, village summary): reg = 1 is one row
-- per registered person (no day); reg = 0 their days with a symptom answer Yes, first day in the period as above.
-- Unscreened = registered - screened, by sex, pregnant woman and child aged 15 or under (on the run's day).
CREATE TABLE IF NOT EXISTS `tbmja_agg_unscreened` (
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NULL,
  `vanset_id`   INT NOT NULL,
  `sex`      CHAR(1) NOT NULL,
  `preg`     TINYINT NOT NULL,
  `child15`  TINYINT NOT NULL,
  `reg`      TINYINT NOT NULL,
  `day`      DATE NULL,
  `prev_day` DATE NULL,
  `first`    TINYINT NOT NULL,
  `people`   INT NOT NULL,
  KEY `ix_unscreened_day` (`day`),
  KEY `ix_unscreened_state` (`state_id`, `day`),
  KEY `ix_unscreened_district` (`district_id`, `day`),
  KEY `ix_unscreened_tu` (`tu_id`, `day`),
  KEY `ix_unscreened_facility` (`facility_id`, `day`),
  KEY `ix_unscreened_village` (`village_id`, `day`),
  KEY `ix_unscreened_vanset` (`vanset_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Analysis pies (TbScreeningService.analysisSliceRow): screened people (a live screening row) by registration day,
-- sex, age at their first screening (bands as tbmja_agg_matrix_day), TB detected, Truenat / X-ray done, symptom
-- present / none on any screening.
CREATE TABLE IF NOT EXISTS `tbmja_agg_analysis` (
  `state_id`    BIGINT NULL,
  `district_id` BIGINT NULL,
  `tu_id`       BIGINT NULL,
  `facility_id` BIGINT NULL,
  `village_id`  BIGINT NULL,
  `vanset_id`   INT NOT NULL,
  `day`      DATE NULL,
  `sex`      CHAR(1) NOT NULL,
  `age_band` TINYINT NOT NULL,
  `pos`      TINYINT NOT NULL,
  `a_tn`     TINYINT NOT NULL,
  `a_cxr`    TINYINT NOT NULL,
  `sym_p`    TINYINT NOT NULL,
  `sym_n`    TINYINT NOT NULL,
  `people`   INT NOT NULL,
  KEY `ix_analysis_day` (`day`),
  KEY `ix_analysis_state` (`state_id`, `day`),
  KEY `ix_analysis_district` (`district_id`, `day`),
  KEY `ix_analysis_tu` (`tu_id`, `day`),
  KEY `ix_analysis_facility` (`facility_id`, `day`),
  KEY `ix_analysis_village` (`village_id`, `day`),
  KEY `ix_analysis_vanset` (`vanset_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Last sync to central per van (SyncService.lastSyncByVan, the dashboard's "data as of" and camp sync columns):
-- the newest SyncedDate / synced_date over the uploaded tables of m_synctabledetail, as of the nightly run.
CREATE TABLE IF NOT EXISTS `tbmja_fact_van_sync` (
  `van_id`    INT NOT NULL,
  `last_sync` DATETIME NOT NULL,
  PRIMARY KEY (`van_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- The beneficiary export's TB columns (TbScreeningService.attachTbColumns): each person's newest row of
-- tb_stoptb_diagnostics (d_), tb_screening (s_), tb_suspected (p_), tb_confirmed_cases (c_) and STOP-TB
-- t_benvisitdetail (v_), same columns and types; *_id NULL = the person has no such row.
CREATE TABLE IF NOT EXISTS `tbmja_fact_ben_tb` (
  `ben_reg_id`        BIGINT NOT NULL,
  `d_id`              BIGINT NULL,
  `d_cxr_done`        TINYINT(1) NULL,
  `d_cxr_result`      VARCHAR(255) NULL,
  `d_tn_done`         TINYINT(1) NULL,
  `d_tn_result`       VARCHAR(255) NULL,
  `s_id`              BIGINT NULL,
  `s_sym`             VARCHAR(255) NULL,
  `p_id`              BIGINT NULL,
  `p_is_tb_confirmed` TINYINT(1) NULL,
  `p_is_confirmed`    TINYINT(1) NULL,
  `p_sputum`          VARCHAR(255) NULL,
  `p_cxr`             VARCHAR(100) NULL,
  `p_cxr_done`        TINYINT(1) NULL,
  `c_id`              INT NULL,
  `v_id`              BIGINT NULL,
  `v_category`        VARCHAR(100) NULL,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Working tables of the pre-computed counts (emptied before and after each run).
CREATE TABLE IF NOT EXISTS `tbmja_stg_vanset_addr` (
  `address_id` BIGINT NOT NULL,
  `vans_hash`  CHAR(64) NOT NULL,
  PRIMARY KEY (`address_id`),
  KEY `ix_stg_vanset_hash` (`vans_hash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_vanset_id` (
  `vanset_id` INT NOT NULL AUTO_INCREMENT,
  `vans_hash` CHAR(64) NOT NULL,
  PRIMARY KEY (`vanset_id`),
  UNIQUE KEY `ux_stg_vanset_hash` (`vans_hash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_ben_agg` (
  `ben_reg_id`        BIGINT NOT NULL,
  `state_id`          BIGINT NULL,
  `district_id`       BIGINT NULL,
  `tu_id`             BIGINT NULL,
  `facility_id`       BIGINT NULL,
  `village_id`        BIGINT NULL,
  `vanset_id`         INT NOT NULL,
  `day`               DATE NULL,
  `perm_state`        VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_district`     VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `perm_sub_district` VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `team_van_id`       INT NULL,
  `team_name`         VARCHAR(100) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL,
  `sex`     CHAR(1) NOT NULL,
  `reached` TINYINT NOT NULL,
  `cxr`     TINYINT NOT NULL,
  `xpres`   TINYINT NOT NULL,
  `tested`  TINYINT NOT NULL,
  `pos`     TINYINT NOT NULL,
  `rif`     TINYINT NOT NULL,
  `drtb`    TINYINT NOT NULL,
  `tx`      TINYINT NOT NULL,
  `sput`    TINYINT NOT NULL DEFAULT 0,
  `naat`    TINYINT NOT NULL DEFAULT 0,
  `cxrd`    TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Follow-up lists: per person, any record of sputum collected (sput), a NAAT / Truenat result (naat) or a chest
-- X-ray done (cxrd) in tb_suspected, tb_stoptb_diagnostics or tb_screening.
CREATE TABLE IF NOT EXISTS `tbmja_stg_gap` (
  `ben_reg_id` BIGINT NOT NULL,
  `sput`       TINYINT NOT NULL DEFAULT 0,
  `naat`       TINYINT NOT NULL DEFAULT 0,
  `cxrd`       TINYINT NOT NULL DEFAULT 0,
  `xabn`       TINYINT NOT NULL DEFAULT 0,
  `sputc`      TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`ben_reg_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_screen_day` (
  `id`         BIGINT NOT NULL AUTO_INCREMENT,
  `ben_reg_id` BIGINT NOT NULL,
  `day`        DATE NULL,
  `sym`        TINYINT NOT NULL,
  `asym`       TINYINT NOT NULL,
  `hist`       TINYINT NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_stg_screen_day_ben` (`ben_reg_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `tbmja_stg_matrix_day` (
  `id`         BIGINT NOT NULL AUTO_INCREMENT,
  `ben_reg_id` BIGINT NOT NULL,
  `day`        DATE NULL,
  `ts`         DATETIME NULL,
  `sym`        TINYINT NOT NULL,
  `cxr_ref`    TINYINT NOT NULL,
  `tn_ref`     TINYINT NOT NULL,
  `sympt`      TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `ix_stg_matrix_day_ben` (`ben_reg_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- master copies

-- Each copied master table's fingerprint (CHECKSUM TABLE + its copy rules) at its last copy. A master whose
-- fingerprint is unchanged is not copied again: its live copy is already current.
CREATE TABLE IF NOT EXISTS `tbmja_etl_table_state` (
  `table_name`  VARCHAR(64) NOT NULL,
  `fingerprint` VARCHAR(255) NOT NULL,
  `copied_at`   DATETIME NOT NULL,
  PRIMARY KEY (`table_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- columns added after the first release

-- Brings a table created before these columns existed up to date. Each call adds the column / index only
-- when the table exists and the column / index does not.

DROP PROCEDURE IF EXISTS v5_add_column;
DROP PROCEDURE IF EXISTS v5_add_index;

DELIMITER $$

CREATE PROCEDURE v5_add_column(IN p_table VARCHAR(64), IN p_column VARCHAR(64), IN p_ddl VARCHAR(255))
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables
               WHERE table_schema = 'db_reporting' AND table_name = p_table)
       AND NOT EXISTS (SELECT 1 FROM information_schema.columns
                       WHERE table_schema = 'db_reporting' AND table_name = p_table AND column_name = p_column) THEN
        SET @v5_sql = CONCAT('ALTER TABLE db_reporting.', p_table, ' ADD COLUMN ', p_column, ' ', p_ddl);
        PREPARE s FROM @v5_sql;
        EXECUTE s;
        DEALLOCATE PREPARE s;
    END IF;
END$$

CREATE PROCEDURE v5_add_index(IN p_table VARCHAR(64), IN p_index VARCHAR(64), IN p_columns VARCHAR(255))
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables
               WHERE table_schema = 'db_reporting' AND table_name = p_table)
       AND NOT EXISTS (SELECT 1 FROM information_schema.statistics
                       WHERE table_schema = 'db_reporting' AND table_name = p_table AND index_name = p_index) THEN
        SET @v5_sql = CONCAT('ALTER TABLE db_reporting.', p_table, ' ADD INDEX ', p_index, ' (', p_columns, ')');
        PREPARE s FROM @v5_sql;
        EXECUTE s;
        DEALLOCATE PREPARE s;
    END IF;
END$$

DELIMITER ;

-- Beneficiary list: details row and sort key
CALL v5_add_column('tbmja_fact_ben_map', 'details_id', 'BIGINT NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'sort_date', 'DATETIME NULL');
CALL v5_add_index('tbmja_fact_ben_map', 'ix_map_sort', 'sort_date, ben_reg_id');

-- Beneficiary list names / search and the profile identity block
CALL v5_add_column('tbmja_fact_ben_map', 'first_name', 'VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'middle_name', 'VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'last_name', 'VARCHAR(50) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'details_reg_id', 'BIGINT NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'ben_account_id', 'BIGINT NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'is_death', 'TINYINT(1) NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'religion', 'VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'community', 'VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'occupation', 'VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'education', 'VARCHAR(45) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'literacy_status', 'VARCHAR(30) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'marital_status', 'VARCHAR(20) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'nikshay_id', 'VARCHAR(255) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'perm_pin_code', 'VARCHAR(8) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_column('tbmja_fact_ben_map', 'preferred_phone', 'VARCHAR(25) CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci NULL');
CALL v5_add_index('tbmja_fact_ben_map', 'ix_map_details_reg', 'details_reg_id');

-- Screened matrix sheet bases
CALL v5_add_column('tbmja_stg_matrix_day', 'sympt', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_agg_matrix_day', 'xpres', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_agg_matrix_day', 'sympt_next', 'DATE NULL');
CALL v5_add_column('tbmja_agg_matrix_day', 'f_sympt', 'TINYINT NOT NULL DEFAULT 0');

-- Follow-up lists
CALL v5_add_column('tbmja_fact_ben', 'sput', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_fact_ben', 'naat', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_fact_ben', 'cxrd', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_stg_ben_agg', 'sput', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_stg_ben_agg', 'naat', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_stg_ben_agg', 'cxrd', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_agg_screen_day', 'sput', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_agg_screen_day', 'naat', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_agg_screen_day', 'cxrd', 'TINYINT NOT NULL DEFAULT 0');

-- Area breakdown: abnormal X-ray, sputum collected
CALL v5_add_column('tbmja_stg_gap', 'xabn', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_stg_gap', 'sputc', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_fact_ben', 'xabn', 'TINYINT NOT NULL DEFAULT 0');
CALL v5_add_column('tbmja_fact_ben', 'sputc', 'TINYINT NOT NULL DEFAULT 0');

DROP PROCEDURE IF EXISTS v5_add_column;
DROP PROCEDURE IF EXISTS v5_add_index;
