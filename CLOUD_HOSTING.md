# Host Reliever on a cloud platform

How to run Reliever in the cloud: deploy the **backend API**, wire **Postgres / Redis / SMS / Maps / FCM**, and point the **Business / Worker / Home** apps at the public API.

Backend-only detail (Docker image, R2, env list): [`reliever-backend/DEPLOY.md`](reliever-backend/DEPLOY.md).

---

## What you host

| Piece | Cloud role |
|-------|------------|
| `reliever-backend` | Always — public HTTPS API |
| PostgreSQL 16 | Managed DB (Railway, Render, Neon, RDS, Cloud SQL, …) |
| Redis 7 | Managed Redis (OTP store in `prod`) |
| Object storage | Optional — Cloudflare R2 / S3 for uploads |
| Flutter apps | Not required on a server: ship **APKs** / store builds, or host **Flutter web** on any static host / CDN |

The API is a normal Docker image + env vars. Same shape on Railway, Render, Fly.io, a VM, or Kubernetes.

---

## Target architecture

```text
Phone / browser
  └─ Business / Worker / Home  ──HTTPS──►  Reliever API (Spring Boot, profile=prod)
                                              ├─ PostgreSQL
                                              ├─ Redis
                                              ├─ MSG91 or Twilio (OTP SMS)
                                              ├─ Google Places / Geocoding (optional)
                                              ├─ Firebase FCM (optional pushes)
                                              └─ R2 / S3 (optional uploads)
```

---

## 1) Provision dependencies

1. **PostgreSQL 16** — create a database (e.g. `reliever`). Copy host, port, user, password, JDBC URL.
2. **Redis 7** — create an instance. Note host, port, password, and whether TLS is required.
3. **SMS provider** (required for `prod`):
   - **MSG91** (India) or **Twilio**
   - Never use `DEV_UI` / never expose OTP in API responses in production
4. **Optional**
   - Google Maps API key (Places API New + Geocoding)
   - Firebase Admin JSON for FCM
   - Cloudflare R2 bucket (see backend `DEPLOY.md`)

---

## 2) Deploy the API

### Build

From `reliever-backend/`:

```bash
docker build -t reliever-backend:latest .
```

Push to your registry if the platform needs it (GHCR, Docker Hub, platform registry).

### Run with production profile

Set at minimum:

```text
SPRING_PROFILES_ACTIVE=prod

RELIEVER_DB_URL=jdbc:postgresql://HOST:5432/reliever
RELIEVER_DB_USERNAME=...
RELIEVER_DB_PASSWORD=...

RELIEVER_REDIS_HOST=...
RELIEVER_REDIS_PORT=6379
RELIEVER_REDIS_PASSWORD=...
RELIEVER_REDIS_SSL=true                 # if the managed Redis requires TLS

RELIEVER_JWT_SECRET=<random-32+-chars>

RELIEVER_OTP_PROVIDER=MSG91             # or TWILIO
RELIEVER_MSG91_AUTH_KEY=...
RELIEVER_MSG91_TEMPLATE_ID=...
RELIEVER_MSG91_SENDER_ID=...

RELIEVER_CORS_ALLOWED_ORIGINS=https://business.yourdomain.com,https://worker.yourdomain.com,https://home.yourdomain.com
```

Optional:

```text
RELIEVER_GOOGLE_MAPS_API_KEY=...
RELIEVER_FCM_CREDENTIALS_JSON={...}     # prefer JSON env on PaaS (no file path)
RELIEVER_STORAGE_ENDPOINT=https://<ACCOUNT_ID>.r2.cloudflarestorage.com
RELIEVER_STORAGE_REGION=auto
RELIEVER_STORAGE_BUCKET=reliever-uploads
RELIEVER_STORAGE_ACCESS_KEY=...
RELIEVER_STORAGE_SECRET_KEY=...
RELIEVER_STORAGE_PATH_STYLE_ACCESS=true
```

### Health check

Platform probe:

```text
GET /actuator/health
```

Expect HTTP 200 and `"status":"UP"`. First boot runs Flyway migrations — watch logs once.

Public URL example: `https://api.yourdomain.com`

---

## 3) Platform cheat-sheets

Pick one PaaS; steps are the same idea everywhere.

### Railway

1. New project → add **PostgreSQL** + **Redis** plugins (or external Neon + Upstash).
2. New service from `reliever-backend` Dockerfile (root of that folder).
3. Set env vars above (`prod` profile). Map `PORT`/8080 as the platform expects.
4. Attach a public domain → HTTPS URL for the API.
5. Create R2 in Cloudflare separately; paste `RELIEVER_STORAGE_*` into Railway.

### Render

1. Create **Web Service** from the Dockerfile in `reliever-backend`.
2. Create **Postgres** + **Redis** (or use managed addons).
3. Set the same `prod` env vars.
4. Health check path: `/actuator/health`.

### Fly.io

1. `fly launch` / deploy the Dockerfile from `reliever-backend`.
2. Attach Fly Postgres / Redis (or external).
3. Set secrets with `fly secrets set ...`.
4. Confirm `https://<app>.fly.dev/actuator/health`.

### VM / VPS (DigitalOcean, AWS EC2, …)

```bash
# On the VM (Docker installed)
cd reliever-backend
docker compose up -d postgres redis   # or use managed DBs instead
docker build -t reliever-backend .
docker run -d --name reliever-api -p 8080:8080 \
  -e SPRING_PROFILES_ACTIVE=prod \
  -e RELIEVER_DB_URL=... \
  # ...rest of env...
  reliever-backend
```

Put **Caddy** or **Nginx** in front for HTTPS (Let’s Encrypt) and proxy to `:8080`.

---

## 4) Point mobile / web apps at the cloud API

Apps bake in the API base URL at **build time** via `--dart-define`.

### Android APKs (phones)

```bash
# Replace with your public API
set API=https://api.yourdomain.com

cd reliever-business
flutter build apk --dart-define=API_BASE_URL=%API%

cd ../reliever-worker
flutter build apk --dart-define=API_BASE_URL=%API%

cd ../reliever-home
flutter build apk --dart-define=API_BASE_URL=%API%
```

Install steps: [`MOBILE_APKS.md`](MOBILE_APKS.md).

### Flutter web (optional hosting)

Build static sites, then host on Cloudflare Pages, Netlify, Firebase Hosting, S3+CloudFront, etc.:

```bash
cd reliever-business
flutter build web --dart-define=API_BASE_URL=https://api.yourdomain.com

cd ../reliever-worker
flutter build web --dart-define=API_BASE_URL=https://api.yourdomain.com

cd ../reliever-home
flutter build web --dart-define=API_BASE_URL=https://api.yourdomain.com
```

Publish each `build/web` folder to its own subdomain, then add those origins to `RELIEVER_CORS_ALLOWED_ORIGINS`.

---

## 5) Suggested rollout checklist

1. Provision Postgres + Redis.
2. Deploy API with `SPRING_PROFILES_ACTIVE=prod` and real OTP provider.
3. Confirm `GET https://api.yourdomain.com/actuator/health` → UP.
4. Smoke OTP: request + verify with a real phone number (SMS arrives).
5. Build Business / Worker / Home against that API URL.
6. Enable Maps, FCM, and R2 when you need address search, pushes, and uploads.
7. Lock down CORS to real app origins only.
8. Rotate `RELIEVER_JWT_SECRET` if it was ever shared or committed.

---

## 6) Security notes for cloud

| Do | Don’t |
|----|--------|
| Use `prod` profile | Ship with `DEV_UI` or `expose-in-response=true` |
| Strong random JWT secret (32+ chars) | Reuse the docker-compose demo secret |
| HTTPS on the public API | Point production apps at plain `http://` |
| Managed DB backups | Expose Postgres/Redis ports to the open internet |
| Restrict Maps/FCM keys | Commit `.env`, service-account JSON, or API keys |

Swagger / OpenAPI is **disabled** in `prod`.

---

## 7) Local vs cloud quick map

| Concern | Local | Cloud |
|---------|-------|-------|
| Profile | `dev` or `docker` | `prod` |
| OTP | `DEV_UI` (shown in UI) | MSG91 / Twilio |
| API URL in apps | `http://localhost:8080` or LAN IP | `https://api.yourdomain.com` |
| Compose | `docker compose up --build` | Platform Dockerfile + managed DB/Redis |

Full backend env reference: [`reliever-backend/.env.example`](reliever-backend/.env.example) and [`reliever-backend/DEPLOY.md`](reliever-backend/DEPLOY.md).
