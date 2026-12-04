CREATE TABLE auth_refresh_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  token_family_id BINARY(16) NOT NULL,
  token_hash BINARY(32) NOT NULL,
  device_label VARCHAR(120) NULL,
  expires_at DATETIME(6) NOT NULL,
  revoked_at DATETIME(6) NULL,
  active_family_guard TINYINT
    GENERATED ALWAYS AS (
      CASE WHEN revoked_at IS NULL THEN 1 ELSE NULL END
    ) STORED,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  last_used_at DATETIME(6) NULL,
  PRIMARY KEY (id),
  CONSTRAINT uq_auth_refresh_sessions_token UNIQUE (token_hash),
  CONSTRAINT uq_auth_refresh_sessions_active_family
    UNIQUE (token_family_id, active_family_guard),
  CONSTRAINT chk_auth_refresh_sessions_expiry
    CHECK (expires_at > created_at),
  CONSTRAINT chk_auth_refresh_sessions_revoked
    CHECK (revoked_at IS NULL OR revoked_at >= created_at),
  CONSTRAINT chk_auth_refresh_sessions_last_used
    CHECK (last_used_at IS NULL OR last_used_at >= created_at),
  INDEX idx_auth_refresh_sessions_user_active
    (user_id, revoked_at, expires_at),
  INDEX idx_auth_refresh_sessions_family
    (token_family_id, created_at),
  CONSTRAINT fk_auth_refresh_sessions_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
