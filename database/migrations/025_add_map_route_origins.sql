ALTER TABLE places
  MODIFY origin_mode ENUM('saved_place', 'traveller_current', 'map_point')
    NOT NULL DEFAULT 'saved_place',
  ADD COLUMN origin_latitude DECIMAL(9,6) NULL AFTER origin_place_id,
  ADD COLUMN origin_longitude DECIMAL(9,6) NULL AFTER origin_latitude,
  ADD CONSTRAINT chk_places_origin_point CHECK (
    (origin_mode <> 'map_point' AND origin_latitude IS NULL AND origin_longitude IS NULL)
    OR
    (origin_mode = 'map_point' AND origin_latitude BETWEEN -90 AND 90
      AND origin_longitude BETWEEN -180 AND 180)
  );
