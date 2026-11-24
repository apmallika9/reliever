-- HOME requester role + home profiles + home service categories on workers/shifts

ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('OWNER', 'WORKER', 'HOME'));

CREATE TABLE home_profiles (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL UNIQUE REFERENCES users (id),
    display_name VARCHAR(160) NOT NULL,
    address_line VARCHAR(255) NOT NULL,
    locality VARCHAR(120) NOT NULL,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_home_profiles_user_id ON home_profiles (user_id);

ALTER TABLE worker_profiles
    ADD COLUMN preferred_home_categories TEXT;

ALTER TABLE shifts
    ALTER COLUMN business_id DROP NOT NULL;

ALTER TABLE shifts
    ADD COLUMN home_id UUID REFERENCES home_profiles (id),
    ADD COLUMN home_service_type VARCHAR(40);

ALTER TABLE shifts
    ADD CONSTRAINT shifts_requester_xor_check
        CHECK (
            (business_id IS NOT NULL AND home_id IS NULL)
            OR (business_id IS NULL AND home_id IS NOT NULL)
        );

CREATE INDEX idx_shifts_home_id ON shifts (home_id);
