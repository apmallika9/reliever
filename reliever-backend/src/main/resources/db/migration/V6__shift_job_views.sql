CREATE TABLE shift_job_views (
    id UUID PRIMARY KEY,
    shift_id UUID NOT NULL REFERENCES shifts (id) ON DELETE CASCADE,
    worker_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT shift_job_views_unique UNIQUE (shift_id, worker_id)
);

CREATE INDEX idx_shift_job_views_shift_id ON shift_job_views (shift_id);
