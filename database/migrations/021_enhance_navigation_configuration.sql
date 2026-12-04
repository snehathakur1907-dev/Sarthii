ALTER TABLE places
  ADD COLUMN place_kind ENUM('home', 'work', 'market', 'custom') NOT NULL DEFAULT 'custom' AFTER name,
  ADD COLUMN origin_mode ENUM('saved_place', 'traveller_current') NOT NULL DEFAULT 'saved_place' AFTER longitude,
  ADD COLUMN origin_place_id BIGINT UNSIGNED NULL AFTER origin_mode,
  ADD COLUMN navigation_origin BOOLEAN NOT NULL DEFAULT FALSE AFTER origin_place_id,
  ADD COLUMN configured_route_type ENUM('walking', 'walking_bus') NULL AFTER navigation_origin,
  ADD COLUMN boarding_latitude DECIMAL(9,6) NULL AFTER configured_route_type,
  ADD COLUMN boarding_longitude DECIMAL(9,6) NULL AFTER boarding_latitude,
  ADD COLUMN exit_latitude DECIMAL(9,6) NULL AFTER boarding_longitude,
  ADD COLUMN exit_longitude DECIMAL(9,6) NULL AFTER exit_latitude,
  ADD COLUMN development_demo BOOLEAN NOT NULL DEFAULT FALSE AFTER exit_longitude,
  ADD CONSTRAINT fk_places_origin_place
    FOREIGN KEY (origin_place_id, traveller_id) REFERENCES places (id, traveller_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT;

UPDATE places
   SET place_kind = CASE LOWER(TRIM(name))
     WHEN 'home' THEN 'home'
     WHEN 'work' THEN 'work'
     WHEN 'market' THEN 'market'
     ELSE 'custom'
   END;
