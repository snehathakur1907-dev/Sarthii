-- Phase 1E.2 manual initialization template.
-- Run the two preflight queries first. If either returns a row, stop and
-- inspect the existing database or account instead of running this file.
SELECT SCHEMA_NAME
FROM INFORMATION_SCHEMA.SCHEMATA
WHERE SCHEMA_NAME = 'sarthi';

SELECT User, Host
FROM mysql.user
WHERE User = 'sarthi_app' AND Host = '127.0.0.1';

-- Replace the placeholder locally before executing. Never commit or share the
-- replacement password, and never execute this template unchanged.
CREATE DATABASE sarthi
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

CREATE USER 'sarthi_app'@'127.0.0.1'
  IDENTIFIED BY 'REPLACE_WITH_STRONG_LOCAL_PASSWORD';

GRANT SELECT, INSERT, UPDATE, DELETE
  ON sarthi.*
  TO 'sarthi_app'@'127.0.0.1';
