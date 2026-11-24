-- Allow EXPIRED status for open shifts past their start time.
ALTER TABLE shifts DROP CONSTRAINT IF EXISTS shifts_status_check;

ALTER TABLE shifts
    ADD CONSTRAINT shifts_status_check
        CHECK (status IN (
            'POSTED',
            'MATCHING',
            'ASSIGNED',
            'EN_ROUTE',
            'CHECKED_IN',
            'COMPLETED',
            'CANCELLED',
            'EXPIRED'
        ));
