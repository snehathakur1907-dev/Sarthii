CREATE TABLE users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  role ENUM('traveller', 'caretaker') NOT NULL,
  display_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NULL,
  phone_e164 VARCHAR(16) NULL,
  password_hash VARCHAR(255) NOT NULL,
  account_status ENUM('pending_verification', 'active', 'disabled') NOT NULL
    DEFAULT 'pending_verification',
  verified_at DATETIME(6) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_users_email UNIQUE (email),
  CONSTRAINT uq_users_phone_e164 UNIQUE (phone_e164),
  CONSTRAINT chk_users_identifier
    CHECK (email IS NOT NULL OR phone_e164 IS NOT NULL),
  CONSTRAINT chk_users_active_verified
    CHECK (
      (account_status = 'active' AND verified_at IS NOT NULL)
      OR account_status <> 'active'
    ),
  INDEX idx_users_role_status (role, account_status)
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
