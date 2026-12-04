CREATE TABLE user_preferences (
  user_id BIGINT UNSIGNED NOT NULL,
  locale CHAR(2) NOT NULL DEFAULT 'en',
  large_text_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  audio_guidance_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  sms_updates_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
    ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (user_id),
  CONSTRAINT chk_user_preferences_locale CHECK (locale IN ('en', 'ne')),
  CONSTRAINT chk_user_preferences_large_text
    CHECK (large_text_enabled IN (0, 1)),
  CONSTRAINT chk_user_preferences_audio
    CHECK (audio_guidance_enabled IN (0, 1)),
  CONSTRAINT chk_user_preferences_sms
    CHECK (sms_updates_enabled IN (0, 1)),
  CONSTRAINT fk_user_preferences_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
