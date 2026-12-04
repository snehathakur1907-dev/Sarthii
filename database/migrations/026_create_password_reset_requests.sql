CREATE TABLE password_reset_requests (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NULL,
  role ENUM('traveller', 'caretaker') NOT NULL,
  identifier_hash BINARY(32) NOT NULL,
  ip_hash BINARY(32) NOT NULL,
  otp_hash BINARY(32) NULL,
  otp_expires_at DATETIME(6) NULL,
  verification_attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
  reset_token_hash BINARY(32) NULL,
  reset_token_expires_at DATETIME(6) NULL,
  email_status ENUM('not_applicable', 'pending', 'accepted', 'failed') NOT NULL DEFAULT 'not_applicable',
  email_provider_id VARCHAR(128) NULL,
  verified_at DATETIME(6) NULL,
  consumed_at DATETIME(6) NULL,
  invalidated_at DATETIME(6) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  KEY idx_password_resets_user_created (user_id, created_at),
  KEY idx_password_resets_identifier_created (identifier_hash, created_at),
  KEY idx_password_resets_ip_created (ip_hash, created_at),
  KEY idx_password_resets_email_daily (email_status, created_at),
  CONSTRAINT fk_password_resets_user FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
