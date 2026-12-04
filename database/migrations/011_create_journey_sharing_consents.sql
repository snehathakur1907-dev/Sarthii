CREATE TABLE journey_sharing_consents (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  journey_id BIGINT UNSIGNED NOT NULL,
  traveller_id BIGINT UNSIGNED NOT NULL,
  traveller_caretaker_link_id BIGINT UNSIGNED NOT NULL,
  granted_by_traveller_id BIGINT UNSIGNED NOT NULL,
  permission_type ENUM('journey_progress', 'live_location') NOT NULL,
  granted_at DATETIME(6) NOT NULL,
  revoked_at DATETIME(6) NULL,
  revoked_by_user_id BIGINT UNSIGNED NULL,
  revocation_reason ENUM('traveller_revoked', 'link_unlinked', 'journey_ended')
    NULL,
  active_consent_guard TINYINT
    GENERATED ALWAYS AS (
      CASE WHEN revoked_at IS NULL THEN 1 ELSE NULL END
    ) STORED,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  CONSTRAINT uq_consents_active_scope
    UNIQUE (
      journey_id,
      traveller_caretaker_link_id,
      permission_type,
      active_consent_guard
    ),
  CONSTRAINT chk_consents_grantor
    CHECK (granted_by_traveller_id = traveller_id),
  CONSTRAINT chk_consents_revocation
    CHECK (
      (
        revoked_at IS NULL
        AND revoked_by_user_id IS NULL
        AND revocation_reason IS NULL
      )
      OR (
        revoked_at IS NOT NULL
        AND revoked_at >= granted_at
        AND (
          (
            revocation_reason = 'journey_ended'
            AND revoked_by_user_id IS NULL
          )
          OR (
            revocation_reason IN ('traveller_revoked', 'link_unlinked')
            AND revoked_by_user_id IS NOT NULL
          )
        )
      )
    ),
  INDEX idx_consents_journey_traveller (journey_id, traveller_id),
  INDEX idx_consents_link_traveller
    (traveller_caretaker_link_id, traveller_id),
  INDEX idx_consents_link_active
    (traveller_caretaker_link_id, permission_type, active_consent_guard),
  INDEX idx_consents_granted_by (granted_by_traveller_id),
  INDEX idx_consents_revoked_by (revoked_by_user_id),
  CONSTRAINT fk_consents_journey_owner
    FOREIGN KEY (journey_id, traveller_id)
    REFERENCES journeys (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_consents_link_owner
    FOREIGN KEY (traveller_caretaker_link_id, traveller_id)
    REFERENCES traveller_caretaker_links (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_consents_granted_by
    FOREIGN KEY (granted_by_traveller_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_consents_revoked_by
    FOREIGN KEY (revoked_by_user_id) REFERENCES users (id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
