-- ADR-0010: store object keys/metadata only — never file bytes in Postgres.
ALTER TABLE worker_profiles
    ADD COLUMN profile_photo_key VARCHAR(512),
    ADD COLUMN profile_photo_content_type VARCHAR(100),
    ADD COLUMN profile_photo_uploaded_at TIMESTAMPTZ,
    ADD COLUMN aadhaar_object_key VARCHAR(512),
    ADD COLUMN aadhaar_content_type VARCHAR(100),
    ADD COLUMN aadhaar_uploaded_at TIMESTAMPTZ,
    ADD COLUMN aadhaar_verification_status VARCHAR(20) NOT NULL DEFAULT 'NOT_SUBMITTED';
