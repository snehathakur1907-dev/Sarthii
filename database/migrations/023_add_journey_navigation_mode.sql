ALTER TABLE journeys
  ADD COLUMN navigation_mode ENUM('real_gps', 'simulation') NOT NULL DEFAULT 'real_gps' AFTER status;
