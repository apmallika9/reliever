-- Reliever core schema (MVP)

CREATE TABLE users (
    id              UUID PRIMARY KEY,
    phone           VARCHAR(20) NOT NULL UNIQUE,
    role            VARCHAR(20) NOT NULL,
    full_name       VARCHAR(120),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    is_verified     BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT users_role_check CHECK (role IN ('OWNER', 'WORKER'))
);

CREATE TABLE shops (
    id              UUID PRIMARY KEY,
    owner_id        UUID NOT NULL REFERENCES users (id),
    name            VARCHAR(160) NOT NULL,
    shop_type       VARCHAR(40) NOT NULL,
    address_line    VARCHAR(255) NOT NULL,
    locality        VARCHAR(120) NOT NULL,
    latitude        DOUBLE PRECISION,
    longitude       DOUBLE PRECISION,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_shops_owner_id ON shops (owner_id);

CREATE TABLE worker_profiles (
    user_id             UUID PRIMARY KEY REFERENCES users (id),
    skills              TEXT,
    preferred_categories TEXT,
    gender              VARCHAR(20),
    availability_status VARCHAR(20) NOT NULL DEFAULT 'UNAVAILABLE',
    rating_avg          NUMERIC(3, 2) NOT NULL DEFAULT 0,
    completed_shifts    INTEGER NOT NULL DEFAULT 0,
    latitude            DOUBLE PRECISION,
    longitude           DOUBLE PRECISION,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT worker_availability_check
        CHECK (availability_status IN ('AVAILABLE', 'UNAVAILABLE', 'AVAILABLE_NOW'))
);

CREATE TABLE shifts (
    id                  UUID PRIMARY KEY,
    shop_id             UUID NOT NULL REFERENCES shops (id),
    role_title          VARCHAR(120) NOT NULL,
    shift_date          DATE NOT NULL,
    start_time          TIME NOT NULL,
    end_time            TIME NOT NULL,
    pay_inr             INTEGER NOT NULL CHECK (pay_inr > 0),
    skills_required     VARCHAR(255),
    gender_preference   VARCHAR(20) NOT NULL DEFAULT 'ANY',
    status              VARCHAR(20) NOT NULL,
    is_urgent           BOOLEAN NOT NULL DEFAULT FALSE,
    assigned_worker_id  UUID REFERENCES users (id),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT shifts_status_check
        CHECK (status IN ('POSTED', 'MATCHING', 'ASSIGNED', 'EN_ROUTE', 'CHECKED_IN', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT shifts_gender_pref_check
        CHECK (gender_preference IN ('ANY', 'MALE', 'FEMALE'))
);

CREATE INDEX idx_shifts_shop_id ON shifts (shop_id);
CREATE INDEX idx_shifts_status ON shifts (status);
CREATE INDEX idx_shifts_shift_date ON shifts (shift_date);

CREATE TABLE shift_interests (
    id              UUID PRIMARY KEY,
    shift_id        UUID NOT NULL REFERENCES shifts (id),
    worker_id       UUID NOT NULL REFERENCES users (id),
    status          VARCHAR(20) NOT NULL DEFAULT 'INTERESTED',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT shift_interests_status_check CHECK (status IN ('INTERESTED', 'WITHDRAWN')),
    CONSTRAINT shift_interests_unique UNIQUE (shift_id, worker_id)
);

CREATE INDEX idx_shift_interests_shift_id ON shift_interests (shift_id);
CREATE INDEX idx_shift_interests_worker_id ON shift_interests (worker_id);
