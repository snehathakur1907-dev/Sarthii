CREATE TABLE route_steps (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  route_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  step_type ENUM('walk', 'wait', 'board', 'ride', 'transfer', 'alight', 'arrive')
    NOT NULL,
  instruction_en VARCHAR(500) NOT NULL,
  instruction_ne VARCHAR(500) NOT NULL,
  landmark_name VARCHAR(150) NULL,
  latitude DECIMAL(9,6) NULL,
  longitude DECIMAL(9,6) NULL,
  image_ref VARCHAR(255) NULL,
  audio_ref VARCHAR(255) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_route_steps_sequence UNIQUE (route_id, sequence_no),
  CONSTRAINT uq_route_steps_id_route UNIQUE (id, route_id),
  CONSTRAINT chk_route_steps_sequence CHECK (sequence_no >= 1),
  CONSTRAINT chk_route_steps_instruction_en
    CHECK (CHAR_LENGTH(TRIM(instruction_en)) > 0),
  CONSTRAINT chk_route_steps_instruction_ne
    CHECK (CHAR_LENGTH(TRIM(instruction_ne)) > 0),
  CONSTRAINT chk_route_steps_coordinates
    CHECK (
      (latitude IS NULL AND longitude IS NULL)
      OR (
        latitude BETWEEN -90 AND 90
        AND longitude BETWEEN -180 AND 180
      )
    ),
  INDEX idx_route_steps_order (route_id, sequence_no),
  CONSTRAINT fk_route_steps_route
    FOREIGN KEY (route_id) REFERENCES routes (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
