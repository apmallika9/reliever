# 0010. Object storage for user uploads (S3-compatible)

- **Status:** Accepted
- **Date:** 2026-07-25

## Context

Workers (and later shops) will upload:

- Profile pictures
- KYC documents such as Aadhaar images/PDFs

Storing binary blobs in PostgreSQL inflates backups, slows DB I/O, and couples file delivery to the API process. Reliever must also stay **portable** across hosts (Compose, Railway, Render, etc.) and avoid locking the domain to a single cloud vendor.

## Decision

1. **Never store file bytes in PostgreSQL.** Persist only metadata (object key, content type, size, uploadedAt, verification status).
2. Store files in an **S3-compatible object store** (Cloudflare R2, AWS S3, MinIO, etc.).
3. Domain code depends on an **`ObjectStorage` port**, not on R2 or AWS APIs.
4. One adapter implements the AWS S3 SDK against a configurable endpoint — works for R2 and S3 via env only.
5. Buckets are **private**. Clients upload/download via **short-lived presigned URLs** issued by the API after JWT auth.
6. Object keys use stable prefixes, e.g. `workers/{userId}/profile/...`, `workers/{userId}/kyc/aadhaar/...`.

Initial provider: **Cloudflare R2** (pairs well with Railway / Render hosting — separate from the PaaS, S3-compatible, no egress fees to the internet). Switching to AWS S3 later is configuration only (`RELIEVER_STORAGE_*`), not a rewrite.

## Consequences

### Positive

- Cheap, scalable blob storage without bloating Postgres
- Vendor-neutral: change endpoint/credentials to move hosts
- Fits mobile clients (direct upload to storage)

### Negative

- Extra moving part (bucket + credentials + CORS on the bucket for browser uploads)
- Aadhaar/KYC requires careful IAM, retention, and access logging (product/compliance follow-up)

### Neutral

- Upload HTTP APIs and Flutter flows are implemented after this foundation
- Virus scanning / async processing can attach later without changing the port
