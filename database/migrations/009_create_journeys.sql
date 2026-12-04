CREATE TABLE journeys (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  traveller_id BIGINT UNSIGNED NOT NULL,
  route_id BIGINT UNSIGNED NOT NULL,
  current_route_step_id BIGINT UNSIGNED NOT NULL,
  status ENUM('active', 'paused', 'completed', 'ended') NOT NULL DEFAULT 'active',
  active_journey_guard TINYINT
    GENERATED ALWAYS AS (
      CASE WHEN status IN ('active', 'paused') THEN 1 ELSE NULL END
    ) STORED,
  started_at DATETIME(6) NOT NULL,
  paused_at DATETIME(6) NULL,
  ended_at DATETIME(6) NULL,
  last_progress_at DATETIME(6) NOT NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_journeys_id_traveller UNIQUE (id, traveller_id),
  CONSTRAINT uq_journeys_active
    UNIQUE (traveller_id, active_journey_guard),
  CONSTRAINT chk_journeys_state
    CHECK (
      (
        status = 'active'
        AND paused_at IS NULL
        AND ended_at IS NULL
      )
      OR (
        status = 'paused'
        AND paused_at IS NOT NULL
        AND ended_at IS NULL
      )
      OR (
        status IN ('completed', 'ended')
        AND ended_at IS NOT NULL
      )
    ),
  INDEX idx_journeys_route_traveller (route_id, traveller_id),
  INDEX idx_journeys_current_step_route (current_route_step_id, route_id),
  INDEX idx_journeys_traveller_status (traveller_id, status, started_at),
  CONSTRAINT fk_journeys_route_owner
    FOREIGN KEY (route_id, traveller_id)
    REFERENCES routes (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_journeys_current_step
    FOREIGN KEY (current_route_step_id, route_id)
    REFERENCES route_steps (id, route_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
