ALTER TABLE worker_profiles
    ADD COLUMN available_until TIME,
    ADD COLUMN vehicle VARCHAR(20) NOT NULL DEFAULT 'BIKE';

ALTER TABLE worker_profiles
    ADD CONSTRAINT worker_profiles_vehicle_check
        CHECK (vehicle IN ('BIKE', 'SCOOTER', 'CAR', 'WALK', 'NONE'));

UPDATE worker_profiles
SET available_until = TIME '20:00:00'
WHERE availability_status IN ('AVAILABLE', 'AVAILABLE_NOW')
  AND available_until IS NULL;
