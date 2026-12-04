CREATE TABLE alert_recipients (
  alert_id BIGINT UNSIGNED NOT NULL,
  traveller_id BIGINT UNSIGNED NOT NULL,
  traveller_caretaker_link_id BIGINT UNSIGNED NOT NULL,
  delivery_status ENUM('pending', 'notified', 'failed') NOT NULL
    DEFAULT 'pending',
  notified_at DATETIME(6) NULL,
  acknowledged_at DATETIME(6) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (alert_id, traveller_caretaker_link_id),
  CONSTRAINT chk_alert_recipients_delivery
    CHECK (
      (delivery_status = 'notified' AND notified_at IS NOT NULL)
      OR
      (delivery_status IN ('pending', 'failed') AND notified_at IS NULL)
    ),
  INDEX idx_alert_recipients_alert_owner (alert_id, traveller_id),
  INDEX idx_alert_recipients_link_owner
    (traveller_caretaker_link_id, traveller_id),
  INDEX idx_alert_recipients_link_ack
    (traveller_caretaker_link_id, acknowledged_at, alert_id),
  CONSTRAINT fk_alert_recipients_alert_owner
    FOREIGN KEY (alert_id, traveller_id)
    REFERENCES alerts (id, created_by_traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_alert_recipients_link_owner
    FOREIGN KEY (traveller_caretaker_link_id, traveller_id)
    REFERENCES traveller_caretaker_links (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
