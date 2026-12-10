-- ==========================================================
-- V40: re-queue households that were never uploaded to central (STOP-750)
--
-- Identity-API used to save the tablet's Processed value as-is, so some households were marked
-- 'P' before they were uploaded. The upload skips 'P' rows, so they never reached central.
-- Resets those households (Processed = 'P' with no SyncedDate / SyncedBy) to 'N' so the next
-- sync uploads them. LastModDate is kept as it was.
--
-- Camp laptops only: skipped on the central server (${isCentralServer} = true, from
-- IS_CENTRAL_SERVER; see FlywayConfig). The migration still completes, so Flyway records V40 as
-- applied either way.
--
-- Idempotent: a second run finds no matching rows.
-- ==========================================================

USE db_identity;

DROP PROCEDURE IF EXISTS v40_reupload_stuck_households;

DELIMITER $$

CREATE PROCEDURE v40_reupload_stuck_households()
BEGIN
    IF '${isCentralServer}' = 'false' THEN

        UPDATE i_householddetails
        SET Processed   = 'N',
            VanSerialNo = IFNULL(VanSerialNo, houseHoldDetailsId),
            LastModDate = LastModDate
        WHERE Processed = 'P'
          AND SyncedDate IS NULL
          AND SyncedBy IS NULL;

    ELSE
        SELECT 'V40 skipped: IS_CENTRAL_SERVER=true (camp laptops only)' AS message;
    END IF;
END$$

DELIMITER ;

SET @old_safe_updates := @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;
CALL v40_reupload_stuck_households();
SET SQL_SAFE_UPDATES = @old_safe_updates;

DROP PROCEDURE IF EXISTS v40_reupload_stuck_households;
