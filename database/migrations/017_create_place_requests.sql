CREATE TABLE place_requests (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  traveller_id BIGINT UNSIGNED NOT NULL,
  traveller_caretaker_link_id BIGINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  request_text VARCHAR(255) NOT NULL,
  status ENUM('pending', 'fulfilled', 'cancelled') NOT NULL DEFAULT 'pending',
  fulfilled_by_user_id BIGINT UNSIGNED NULL,
  fulfilled_place_id BIGINT UNSIGNED NULL,
  created_at DATETIME(6) NOT NULL,
  fulfilled_at DATETIME(6) NULL,
  cancelled_at DATETIME(6) NULL,
  cancellation_reason ENUM('traveller_cancelled', 'link_unlinked') NULL,
  updated_at DATETIME(6) NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT chk_place_requests_requester
    CHECK (requested_by_user_id = traveller_id),
  CONSTRAINT chk_place_requests_text
    CHECK (CHAR_LENGTH(TRIM(request_text)) > 0),
  CONSTRAINT chk_place_requests_state
    CHECK (
      (
        status = 'pending'
        AND fulfilled_by_user_id IS NULL
        AND fulfilled_place_id IS NULL
        AND fulfilled_at IS NULL
        AND cancelled_at IS NULL
        AND cancellation_reason IS NULL
      )
      OR (
        status = 'fulfilled'
        AND fulfilled_by_user_id IS NOT NULL
        AND fulfilled_place_id IS NOT NULL
        AND fulfilled_at IS NOT NULL
        AND cancelled_at IS NULL
        AND cancellation_reason IS NULL
      )
      OR (
        status = 'cancelled'
        AND fulfilled_by_user_id IS NULL
        AND fulfilled_place_id IS NULL
        AND fulfilled_at IS NULL
        AND cancelled_at IS NOT NULL
        AND cancellation_reason IS NOT NULL
      )
    ),
  INDEX idx_place_requests_traveller_status
    (traveller_id, status, id),
  INDEX idx_place_requests_link_status
    (traveller_caretaker_link_id, status, id),
  INDEX idx_place_requests_requested_by (requested_by_user_id),
  INDEX idx_place_requests_fulfilled_by (fulfilled_by_user_id),
  INDEX idx_place_requests_fulfilled_place
    (fulfilled_place_id, traveller_id),
  CONSTRAINT fk_place_requests_traveller
    FOREIGN KEY (traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_place_requests_target_link
    FOREIGN KEY (traveller_caretaker_link_id, traveller_id)
    REFERENCES traveller_caretaker_links (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_place_requests_requested_by
    FOREIGN KEY (requested_by_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_place_requests_fulfilled_by
    FOREIGN KEY (fulfilled_by_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_place_requests_fulfilled_place
    FOREIGN KEY (fulfilled_place_id, traveller_id)
    REFERENCES places (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
