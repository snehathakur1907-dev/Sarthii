ALTER TABLE alerts
  DROP FOREIGN KEY fk_alerts_journey_owner,
  MODIFY journey_id BIGINT UNSIGNED NULL,
  ADD COLUMN idempotency_key BINARY(16) NULL AFTER alert_type;

UPDATE alerts
   SET idempotency_key = UUID_TO_BIN(UUID())
 WHERE idempotency_key IS NULL;

ALTER TABLE alerts
  MODIFY idempotency_key BINARY(16) NOT NULL,
  ADD CONSTRAINT uq_alerts_traveller_idempotency
    UNIQUE (created_by_traveller_id, idempotency_key),
  ADD CONSTRAINT chk_alerts_journey_context
    CHECK (
      journey_id IS NOT NULL
      OR (
        alert_type IN ('help_request', 'lost', 'cannot_find_destination')
        AND route_step_id IS NULL
      )
    ),
  ADD CONSTRAINT fk_alerts_journey_owner
    FOREIGN KEY (journey_id, created_by_traveller_id)
    REFERENCES journeys (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT;

ALTER TABLE alert_recipients
  ADD COLUMN contact_access_granted_at DATETIME(6) NULL
    AFTER acknowledged_at,
  ADD COLUMN contact_access_expires_at DATETIME(6) NULL
    AFTER contact_access_granted_at,
  ADD CONSTRAINT chk_alert_recipients_contact_access
    CHECK (
      (
        contact_access_granted_at IS NULL
        AND contact_access_expires_at IS NULL
      )
      OR (
        contact_access_granted_at IS NOT NULL
        AND contact_access_expires_at > contact_access_granted_at
      )
    ),
  ADD INDEX idx_alert_recipients_contact_access
    (traveller_caretaker_link_id, contact_access_expires_at, alert_id);
