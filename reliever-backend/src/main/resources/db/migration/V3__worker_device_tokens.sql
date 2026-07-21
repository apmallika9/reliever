CREATE TABLE worker_device_tokens (
    id          UUID PRIMARY KEY,
    user_id     UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token       VARCHAR(512) NOT NULL,
    platform    VARCHAR(20) NOT NULL DEFAULT 'ANDROID',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT worker_device_tokens_platform_check
        CHECK (platform IN ('ANDROID', 'IOS', 'WEB')),
    CONSTRAINT worker_device_tokens_token_unique UNIQUE (token)
);

CREATE INDEX idx_worker_device_tokens_user_id ON worker_device_tokens (user_id);
