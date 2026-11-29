-- Sarthi local database setup (MySQL 8.0 or newer).
--
-- Do NOT run this file directly. First copy it to initialize.local.sql
-- (that name is ignored by Git), then replace the password placeholder in the
-- copy with your own local password. Use the same password as DB_PASSWORD in
-- backend/.env.
--
-- Run it once as the MySQL root (admin) user. If the database or the user
-- already exists, MySQL stops with an error and changes nothing that exists.

CREATE DATABASE sarthi
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

CREATE USER 'sarthi_app'@'localhost'
  IDENTIFIED BY 'REPLACE_WITH_STRONG_LOCAL_PASSWORD';

CREATE USER 'sarthi_app'@'127.0.0.1'
  IDENTIFIED BY 'REPLACE_WITH_STRONG_LOCAL_PASSWORD';

-- The app user can read and write data but cannot change the table structure.
GRANT SELECT, INSERT, UPDATE, DELETE ON sarthi.* TO 'sarthi_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON sarthi.* TO 'sarthi_app'@'127.0.0.1';
