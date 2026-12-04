CREATE TABLE link_requests (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  link_code_id BIGINT UNSIGNED NOT NULL,
  traveller_id BIGINT UNSIGNED NOT NULL,
  caretaker_id BIGINT UNSIGNED NOT NULL,
  status ENUM('pending', 'approved', 'declined', 'cancelled') NOT NULL
    DEFAULT 'pending',
  pending_pair_guard TINYINT
    GENERATED ALWAYS AS (
      CASE WHEN status = 'pending' THEN 1 ELSE NULL END
    ) STORED,
  requested_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  decided_at DATETIME(6) NULL,
  decision_by_traveller_id BIGINT UNSIGNED NULL,
  cancelled_at DATETIME(6) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_link_requests_code UNIQUE (link_code_id),
  CONSTRAINT uq_link_requests_identity
    UNIQUE (id, traveller_id, caretaker_id),
  CONSTRAINT uq_link_requests_pending_pair
    UNIQUE (traveller_id, caretaker_id, pending_pair_guard),
  CONSTRAINT chk_link_requests_distinct_users
    CHECK (traveller_id <> caretaker_id),
  CONSTRAINT chk_link_requests_state
    CHECK (
      (
        status = 'pending'
        AND decided_at IS NULL
        AND decision_by_traveller_id IS NULL
        AND cancelled_at IS NULL
      )
      OR (
        status IN ('approved', 'declined')
        AND decided_at IS NOT NULL
        AND decision_by_traveller_id = traveller_id
        AND cancelled_at IS NULL
      )
      OR (
        status = 'cancelled'
        AND decided_at IS NULL
        AND decision_by_traveller_id IS NULL
        AND cancelled_at IS NOT NULL
      )
    ),
  INDEX idx_link_requests_code_traveller (link_code_id, traveller_id),
  INDEX idx_link_requests_traveller_status
    (traveller_id, status, requested_at),
  INDEX idx_link_requests_caretaker_status
    (caretaker_id, status, requested_at),
  INDEX idx_link_requests_decision_by (decision_by_traveller_id),
  CONSTRAINT fk_link_requests_code_owner
    FOREIGN KEY (link_code_id, traveller_id)
    REFERENCES link_codes (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_link_requests_traveller
    FOREIGN KEY (traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_link_requests_caretaker
    FOREIGN KEY (caretaker_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_link_requests_decision_traveller
    FOREIGN KEY (decision_by_traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
