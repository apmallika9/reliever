ALTER TABLE worker_profiles
    ADD COLUMN work_radius_km INTEGER NOT NULL DEFAULT 5;

ALTER TABLE worker_profiles
    ADD CONSTRAINT worker_profiles_radius_check CHECK (work_radius_km > 0 AND work_radius_km <= 50);
