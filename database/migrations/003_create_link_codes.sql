CREATE TABLE link_codes (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  traveller_id BIGINT UNSIGNED NOT NULL,
  code_hash BINARY(32) NOT NULL,
  expires_at DATETIME(6) NOT NULL,
  consumed_at DATETIME(6) NULL,
  revoked_at DATETIME(6) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_link_codes_hash UNIQUE (code_hash),
  CONSTRAINT uq_link_codes_id_traveller UNIQUE (id, traveller_id),
  CONSTRAINT chk_link_codes_expiry CHECK (expires_at > created_at),
  CONSTRAINT chk_link_codes_single_outcome
    CHECK (consumed_at IS NULL OR revoked_at IS NULL),
  INDEX idx_link_codes_traveller_expiry (traveller_id, expires_at),
  INDEX idx_link_codes_expiry (expires_at),
  CONSTRAINT fk_link_codes_traveller
    FOREIGN KEY (traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
