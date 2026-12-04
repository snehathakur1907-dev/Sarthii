SET @migration_sql = IF(
  (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = '_schema_migrations'
      AND INDEX_NAME = 'uq_schema_migrations_table'
  ) = 1,
  'ALTER TABLE _schema_migrations DROP INDEX uq_schema_migrations_table',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

SET @migration_sql = IF(
  (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'users'
      AND COLUMN_NAME = 'activated_at'
  ) = 0,
  'ALTER TABLE users ADD COLUMN activated_at DATETIME(6) NULL AFTER account_status',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

SET @migration_sql = IF(
  (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'users'
      AND CONSTRAINT_NAME = 'chk_users_active_verified'
      AND CONSTRAINT_TYPE = 'CHECK'
  ) = 1,
  'ALTER TABLE users DROP CHECK chk_users_active_verified',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

UPDATE users
SET activated_at = COALESCE(activated_at, verified_at, created_at)
WHERE account_status = 'active';

UPDATE users
SET verified_at = NULL
WHERE email LIKE '%@sarthi-demo.example';

SET @migration_sql = IF(
  (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'users'
      AND CONSTRAINT_NAME = 'chk_users_active_activated'
      AND CONSTRAINT_TYPE = 'CHECK'
  ) = 0,
  'ALTER TABLE users ADD CONSTRAINT chk_users_active_activated CHECK (account_status <> ''active'' OR activated_at IS NOT NULL)',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;
