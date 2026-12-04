CREATE TABLE journey_events (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  journey_id BIGINT UNSIGNED NOT NULL,
  actor_user_id BIGINT UNSIGNED NULL,
  route_step_id BIGINT UNSIGNED NULL,
  event_type ENUM(
    'started',
    'step_completed',
    'paused',
    'resumed',
    'delay_reported',
    'arrived',
    'ended'
  ) NOT NULL,
  idempotency_key BINARY(16) NOT NULL,
  occurred_at DATETIME(6) NOT NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_journey_events_idempotency UNIQUE (idempotency_key),
  INDEX idx_journey_events_timeline (journey_id, occurred_at, id),
  INDEX idx_journey_events_actor (actor_user_id),
  INDEX idx_journey_events_route_step (route_step_id),
  CONSTRAINT fk_journey_events_journey
    FOREIGN KEY (journey_id) REFERENCES journeys (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_journey_events_actor
    FOREIGN KEY (actor_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_journey_events_route_step
    FOREIGN KEY (route_step_id) REFERENCES route_steps (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
