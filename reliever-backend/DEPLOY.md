# Deploying Reliever Backend (portable)

This guide is **platform-agnostic**. The API is a standard Docker image + env vars.
It runs the same on local Compose, Railway, Render, Fly.io, a VM, or Kubernetes.

No vendor SDKs or platform-specific config files are required.

## What to run

| Component | How |
|-----------|-----|
| API | Build `Dockerfile` → run container with `SPRING_PROFILES_ACTIVE=prod` |
| PostgreSQL 16 | Any managed or self-hosted Postgres |
| Redis 7 | Any managed or self-hosted Redis (OTP store in prod) |
| Object storage | **Cloudflare R2** (chosen for Railway deploy). S3/MinIO still work via the same env vars. |

Do **not** embed Postgres/Redis inside the API image. Do **not** store file bytes in Postgres.

## Cloudflare R2 setup (Railway)

R2 is **not** Railway storage — create it in the [Cloudflare dashboard](https://dash.cloudflare.com/) → **R2**, then paste credentials into Railway as env vars.

1. Create a bucket, e.g. `reliever-uploads` (private; no public access).
2. **R2 → Manage R2 API Tokens** → Create token with Object Read & Write on that bucket.
3. Copy **Access Key ID**, **Secret Access Key**, and the **S3 API** endpoint  
   `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`.
4. On the bucket, open **Settings → CORS** and allow PUT/GET from your app origins (Flutter web / local ports if needed), e.g.:

```json
[
  {
    "AllowedOrigins": [
      "http://localhost:*",
      "https://*.ngrok-free.dev",
      "https://your-worker-app.example.com"
    ],
    "AllowedMethods": ["GET", "PUT", "HEAD"],
    "AllowedHeaders": ["*"],
    "ExposeHeaders": ["ETag"],
    "MaxAgeSeconds": 3600
  }
]
```

5. Set these on the Railway API service (and optionally in local `.env` to test uploads):

```text
RELIEVER_STORAGE_ENDPOINT=https://<ACCOUNT_ID>.r2.cloudflarestorage.com
RELIEVER_STORAGE_REGION=auto
RELIEVER_STORAGE_BUCKET=reliever-uploads
RELIEVER_STORAGE_ACCESS_KEY=<R2 Access Key ID>
RELIEVER_STORAGE_SECRET_KEY=<R2 Secret Access Key>
RELIEVER_STORAGE_PATH_STYLE_ACCESS=true
```

Native mobile apps upload via presigned URLs and usually do not need browser CORS; CORS matters for **Flutter web** and browser-based tools.

## Build the image

From `reliever-backend/`:

```bash
docker build -t reliever-backend:latest .
```

## Required environment (prod)

```text
SPRING_PROFILES_ACTIVE=prod

RELIEVER_DB_URL=jdbc:postgresql://HOST:5432/reliever
RELIEVER_DB_USERNAME=...
RELIEVER_DB_PASSWORD=...

RELIEVER_REDIS_HOST=...
RELIEVER_REDIS_PORT=6379
RELIEVER_REDIS_PASSWORD=...          # empty if Redis has no auth
RELIEVER_REDIS_SSL=false             # true if the Redis endpoint requires TLS

RELIEVER_JWT_SECRET=<random-32+-chars>

RELIEVER_OTP_PROVIDER=MSG91          # or TWILIO — never DEV_UI in prod
RELIEVER_MSG91_AUTH_KEY=...
RELIEVER_MSG91_TEMPLATE_ID=...
RELIEVER_MSG91_SENDER_ID=...          # optional depending on template

RELIEVER_CORS_ALLOWED_ORIGINS=https://business.example.com,https://worker.example.com
```

### Optional

```text
RELIEVER_GOOGLE_MAPS_API_KEY=...
RELIEVER_GOOGLE_MAPS_REGION_CODES=in
RELIEVER_GOOGLE_PLACES_BASE_URL=https://places.googleapis.com
RELIEVER_GOOGLE_GEOCODING_BASE_URL=https://maps.googleapis.com

RELIEVER_FCM_CREDENTIALS_JSON={...}  # prefer JSON env over file path on PaaS
```

Object storage for Railway is configured under **Cloudflare R2 setup** above (same `RELIEVER_STORAGE_*` names).

## Health check

Configure the platform health probe to:

```text
GET /actuator/health
```

Expect HTTP 200 and `"status":"UP"`.

## Suggested rollout

1. Provision Postgres + Redis.
2. Deploy API container with the env above.
3. Confirm Flyway migrations applied (logs on first boot).
4. Smoke test: `POST /api/v1/auth/otp/request` + verify (real SMS provider).
5. Enable Maps / FCM; enable R2 (`RELIEVER_STORAGE_*`) before relying on profile/KYC uploads.

## Local parity

```bash
docker compose up --build
```

Uses profile `docker` (Compose service hostnames). Same image shape as production; only env/profile differ.

## Switching hosts later

Move the same image and env var names to another provider. You should only need to:

1. Point DNS / public URL at the new API.
2. Update `RELIEVER_DB_*`, `RELIEVER_REDIS_*`, and CORS origins.
3. Re-set secrets (JWT, MSG91/Twilio, Maps, FCM, storage).
4. Point `RELIEVER_STORAGE_*` at the same or a new S3-compatible bucket (keys stay portable).

No code changes for a typical PaaS move.
