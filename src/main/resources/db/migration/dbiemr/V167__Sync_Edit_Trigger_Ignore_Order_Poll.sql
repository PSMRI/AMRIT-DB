-- Follow-up to V166 for tb_diagnostic_order.
--
-- The vendor poller records every poll of an open order on the order row (last_polled_at and the
-- retry count), every few seconds, and deliberately leaves Processed alone when the poll brought
-- nothing new. The V166 trigger counted that write as an edit, so every open order that had been
-- uploaded went back to 'U' within a minute and was uploaded again on every sync.
--
-- An update that changes last_polled_at is the poller's own write and is now left alone, like the
-- sync's own writes. When a poll does bring a change, the poller sets Processed itself.

DROP TRIGGER IF EXISTS `trg_sync_edit_tb_diagnostic_order`;
CREATE TRIGGER `trg_sync_edit_tb_diagnostic_order` BEFORE UPDATE ON `tb_diagnostic_order` FOR EACH ROW
  SET NEW.Processed = IF(OLD.Processed = 'P' AND NEW.Processed = 'P' AND NEW.SyncedDate <=> OLD.SyncedDate AND NEW.VanSerialNo <=> OLD.VanSerialNo AND NEW.CentralID <=> OLD.CentralID AND NEW.LastDownSyncDate <=> OLD.LastDownSyncDate AND NEW.last_polled_at <=> OLD.last_polled_at AND (SELECT SettingValue FROM db_iemr.t_sync_local_setting WHERE SettingName = 'van_edit_resync') = '1', 'U', NEW.Processed);
