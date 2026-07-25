-- Rename shops → businesses (domain type Business / BusinessType).

ALTER TABLE shops RENAME TO businesses;

ALTER TABLE businesses RENAME COLUMN shop_type TO business_type;

ALTER INDEX idx_shops_owner_id RENAME TO idx_businesses_owner_id;

ALTER TABLE shifts RENAME COLUMN shop_id TO business_id;

ALTER INDEX idx_shifts_shop_id RENAME TO idx_shifts_business_id;

ALTER TABLE shifts RENAME COLUMN shop_rating_stars TO business_rating_stars;

DO $$
BEGIN
    ALTER TABLE shifts RENAME CONSTRAINT shifts_shop_rating_check TO shifts_business_rating_check;
EXCEPTION
    WHEN undefined_object THEN
        NULL;
END $$;

DO $$
BEGIN
    ALTER TABLE shifts RENAME CONSTRAINT shifts_shop_id_fkey TO shifts_business_id_fkey;
EXCEPTION
    WHEN undefined_object THEN
        NULL;
END $$;
