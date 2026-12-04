CREATE TABLE journey_locations (
  journey_id BIGINT UNSIGNED NOT NULL,
  latitude DECIMAL(9,6) NOT NULL,
  longitude DECIMAL(9,6) NOT NULL,
  accuracy_metres DECIMAL(7,2) NOT NULL,
  observed_at DATETIME(6) NOT NULL,
  received_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (journey_id),
  CONSTRAINT chk_journey_locations_latitude CHECK (latitude BETWEEN -90 AND 90),
  CONSTRAINT chk_journey_locations_longitude CHECK (longitude BETWEEN -180 AND 180),
  CONSTRAINT chk_journey_locations_accuracy CHECK (accuracy_metres >= 0),
  INDEX idx_journey_locations_observed (observed_at),
  CONSTRAINT fk_journey_locations_journey
    FOREIGN KEY (journey_id) REFERENCES journeys (id)
    ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
