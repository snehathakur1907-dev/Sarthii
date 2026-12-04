CREATE TABLE alerts (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  journey_id BIGINT UNSIGNED NOT NULL,
  created_by_traveller_id BIGINT UNSIGNED NOT NULL,
  route_step_id BIGINT UNSIGNED NULL,
  alert_type ENUM(
    'help_request',
    'lost',
    'missed_stop',
    'delay',
    'cannot_find_destination'
  ) NOT NULL,
  status ENUM('open', 'resolved', 'cancelled') NOT NULL DEFAULT 'open',
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  resolved_at DATETIME(6) NULL,
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_alerts_id_traveller UNIQUE (id, created_by_traveller_id),
  CONSTRAINT chk_alerts_state
    CHECK (
      (status = 'open' AND resolved_at IS NULL)
      OR
      (status IN ('resolved', 'cancelled') AND resolved_at IS NOT NULL)
    ),
  INDEX idx_alerts_journey_owner (journey_id, created_by_traveller_id),
  INDEX idx_alerts_journey_status (journey_id, status, created_at),
  INDEX idx_alerts_route_step (route_step_id),
  CONSTRAINT fk_alerts_journey_owner
    FOREIGN KEY (journey_id, created_by_traveller_id)
    REFERENCES journeys (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_alerts_route_step
    FOREIGN KEY (route_step_id) REFERENCES route_steps (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
