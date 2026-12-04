CREATE TABLE journey_simulation_locations (
  journey_id BIGINT UNSIGNED NOT NULL,
  route_step_id BIGINT UNSIGNED NOT NULL,
  latitude DECIMAL(9,6) NOT NULL,
  longitude DECIMAL(9,6) NOT NULL,
  observed_at DATETIME(6) NOT NULL,
  PRIMARY KEY (journey_id),
  CONSTRAINT fk_simulation_journey FOREIGN KEY (journey_id) REFERENCES journeys (id)
    ON UPDATE RESTRICT ON DELETE CASCADE,
  CONSTRAINT fk_simulation_step FOREIGN KEY (route_step_id) REFERENCES route_steps (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT chk_simulation_latitude CHECK (latitude BETWEEN -90 AND 90),
  CONSTRAINT chk_simulation_longitude CHECK (longitude BETWEEN -180 AND 180)
) ENGINE = InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;
