ALTER TABLE routes
  MODIFY route_type ENUM('easiest', 'fastest', 'less_walking', 'walking', 'walking_bus') NOT NULL,
  ADD COLUMN geometry_json JSON NULL AFTER transport_summary,
  ADD COLUMN distance_metres INT UNSIGNED NULL AFTER geometry_json,
  ADD COLUMN boarding_latitude DECIMAL(9,6) NULL AFTER distance_metres,
  ADD COLUMN boarding_longitude DECIMAL(9,6) NULL AFTER boarding_latitude,
  ADD COLUMN exit_latitude DECIMAL(9,6) NULL AFTER boarding_longitude,
  ADD COLUMN exit_longitude DECIMAL(9,6) NULL AFTER exit_latitude,
  ADD COLUMN development_demo BOOLEAN NOT NULL DEFAULT FALSE AFTER exit_longitude,
  ADD CONSTRAINT chk_routes_bus_points CHECK (
    (route_type <> 'walking_bus' AND boarding_latitude IS NULL AND boarding_longitude IS NULL
      AND exit_latitude IS NULL AND exit_longitude IS NULL)
    OR
    (route_type = 'walking_bus' AND boarding_latitude BETWEEN -90 AND 90
      AND boarding_longitude BETWEEN -180 AND 180 AND exit_latitude BETWEEN -90 AND 90
      AND exit_longitude BETWEEN -180 AND 180)
  );
