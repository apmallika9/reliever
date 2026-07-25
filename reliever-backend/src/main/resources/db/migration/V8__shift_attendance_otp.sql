ALTER TABLE shifts
    ADD COLUMN start_otp VARCHAR(6),
    ADD COLUMN end_otp VARCHAR(6),
    ADD COLUMN start_otp_verified_at TIMESTAMPTZ,
    ADD COLUMN end_otp_verified_at TIMESTAMPTZ,
    ADD COLUMN payment_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    ADD COLUMN en_route_at TIMESTAMPTZ,
    ADD COLUMN checked_in_at TIMESTAMPTZ,
    ADD COLUMN completed_at TIMESTAMPTZ,
    ADD COLUMN late_arrival BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN worker_rating_stars INTEGER,
    ADD COLUMN shop_rating_stars INTEGER;

ALTER TABLE shifts
    ADD CONSTRAINT shifts_payment_status_check
        CHECK (payment_status IN ('PENDING', 'RELEASED'));

ALTER TABLE shifts
    ADD CONSTRAINT shifts_worker_rating_check
        CHECK (worker_rating_stars IS NULL OR (worker_rating_stars BETWEEN 1 AND 5));

ALTER TABLE shifts
    ADD CONSTRAINT shifts_shop_rating_check
        CHECK (shop_rating_stars IS NULL OR (shop_rating_stars BETWEEN 1 AND 5));
