ALTER TABLE alert_recipients
  MODIFY contact_access_granted_at DATETIME(6) NULL,
  MODIFY contact_access_expires_at DATETIME(6) NULL;
