UPDATE m_synctabledetail
SET Deleted = b'0'
  WHERE TableName = 'i_ben_flow_outreach'
  AND SyncTableDetailID = 71;