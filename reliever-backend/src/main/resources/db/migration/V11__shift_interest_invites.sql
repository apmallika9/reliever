-- Allow business-initiated invites on shift_interests.
ALTER TABLE shift_interests DROP CONSTRAINT IF EXISTS shift_interests_status_check;

ALTER TABLE shift_interests
    ADD CONSTRAINT shift_interests_status_check
        CHECK (status IN ('INTERESTED', 'WITHDRAWN', 'INVITED'));

ALTER TABLE shift_interests
    ADD COLUMN IF NOT EXISTS business_invited BOOLEAN NOT NULL DEFAULT FALSE;
