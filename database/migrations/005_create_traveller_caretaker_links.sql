CREATE TABLE traveller_caretaker_links (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  traveller_id BIGINT UNSIGNED NOT NULL,
  caretaker_id BIGINT UNSIGNED NOT NULL,
  latest_approved_request_id BIGINT UNSIGNED NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  approved_at DATETIME(6) NOT NULL,
  unlinked_at DATETIME(6) NULL,
  unlinked_by_user_id BIGINT UNSIGNED NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_links_pair UNIQUE (traveller_id, caretaker_id),
  CONSTRAINT uq_links_latest_request UNIQUE (latest_approved_request_id),
  CONSTRAINT uq_links_id_traveller UNIQUE (id, traveller_id),
  CONSTRAINT chk_links_distinct_users CHECK (traveller_id <> caretaker_id),
  CONSTRAINT chk_links_active CHECK (active IN (0, 1)),
  CONSTRAINT chk_links_state
    CHECK (
      (active = TRUE AND unlinked_at IS NULL AND unlinked_by_user_id IS NULL)
      OR
      (active = FALSE AND unlinked_at IS NOT NULL AND unlinked_by_user_id IS NOT NULL)
    ),
  INDEX idx_links_request_pair
    (latest_approved_request_id, traveller_id, caretaker_id),
  INDEX idx_links_caretaker_active (caretaker_id, active, traveller_id),
  INDEX idx_links_traveller_active (traveller_id, active, caretaker_id),
  INDEX idx_links_unlinked_by (unlinked_by_user_id),
  CONSTRAINT fk_links_traveller
    FOREIGN KEY (traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_links_caretaker
    FOREIGN KEY (caretaker_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_links_approved_request
    FOREIGN KEY (latest_approved_request_id, traveller_id, caretaker_id)
    REFERENCES link_requests (id, traveller_id, caretaker_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_links_unlinked_by
    FOREIGN KEY (unlinked_by_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
