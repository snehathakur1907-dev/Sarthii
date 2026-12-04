CREATE TABLE routes (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  traveller_id BIGINT UNSIGNED NOT NULL,
  origin_place_id BIGINT UNSIGNED NOT NULL,
  destination_place_id BIGINT UNSIGNED NOT NULL,
  route_type ENUM('easiest', 'fastest', 'less_walking') NOT NULL,
  display_name VARCHAR(120) NOT NULL,
  estimated_minutes SMALLINT UNSIGNED NULL,
  transport_summary VARCHAR(255) NULL,
  version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  verification_status ENUM('draft', 'verified', 'retired') NOT NULL
    DEFAULT 'draft',
  verification_source VARCHAR(255) NULL,
  verified_at DATETIME(6) NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  selectable_route_guard TINYINT
    GENERATED ALWAYS AS (
      CASE
        WHEN active = TRUE AND verification_status = 'verified' THEN 1
        ELSE NULL
      END
    ) STORED,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_routes_id_traveller UNIQUE (id, traveller_id),
  CONSTRAINT uq_routes_version
    UNIQUE (
      traveller_id,
      origin_place_id,
      destination_place_id,
      route_type,
      version
    ),
  CONSTRAINT uq_routes_selectable
    UNIQUE (
      traveller_id,
      origin_place_id,
      destination_place_id,
      route_type,
      selectable_route_guard
    ),
  CONSTRAINT chk_routes_distinct_places
    CHECK (origin_place_id <> destination_place_id),
  CONSTRAINT chk_routes_version CHECK (version >= 1),
  CONSTRAINT chk_routes_estimate
    CHECK (estimated_minutes IS NULL OR estimated_minutes > 0),
  CONSTRAINT chk_routes_active CHECK (active IN (0, 1)),
  CONSTRAINT chk_routes_verification
    CHECK (
      (verification_status = 'draft' AND verified_at IS NULL)
      OR
      (verification_status IN ('verified', 'retired') AND verified_at IS NOT NULL)
    ),
  CONSTRAINT chk_routes_retired_inactive
    CHECK (verification_status <> 'retired' OR active = FALSE),
  INDEX idx_routes_lookup
    (
      traveller_id,
      origin_place_id,
      destination_place_id,
      active,
      verification_status
    ),
  INDEX idx_routes_origin_owner (origin_place_id, traveller_id),
  INDEX idx_routes_destination_owner (destination_place_id, traveller_id),
  INDEX idx_routes_created_by (created_by_user_id),
  CONSTRAINT fk_routes_origin_place
    FOREIGN KEY (origin_place_id, traveller_id)
    REFERENCES places (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_routes_destination_place
    FOREIGN KEY (destination_place_id, traveller_id)
    REFERENCES places (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_routes_created_by
    FOREIGN KEY (created_by_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
