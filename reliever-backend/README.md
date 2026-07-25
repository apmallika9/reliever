# Reliever Backend

Java / Spring Boot modular monolith for Reliever Business and Reliever Worker apps.

## Stack

| Layer | Technology |
|-------|------------|
| Runtime | Java 21 |
| Framework | Spring Boot 3.4 |
| Database | PostgreSQL 16 + Flyway |
| Cache | Redis 7 |
| Auth | JWT (stateless) + phone OTP |
| API docs | OpenAPI / Swagger UI |
| Quality | Checkstyle, integration tests (Testcontainers) |

## Prerequisites

- Java 21+ (Eclipse Temurin recommended)
- Docker (optional — Postgres can be local; Redis optional in dev via in-memory OTP)

## Quick start

```bash
cd reliever-backend
docker compose up -d postgres redis   # deps only (optional if using local Postgres)
copy .env.example .env                # Windows — edit secrets; .env is loaded on startup
.\mvnw.cmd spring-boot:run            # defaults to `dev` profile if none set
```

Or run the full stack in Docker (API + Postgres + Redis):

```bash
cd reliever-backend
docker compose up --build
```

- Profile `docker` is used for the API container (Redis OTP store, hostnames `postgres` / `redis`).
- Profile `prod` still requires explicit env: DB, Redis, JWT, and `RELIEVER_OTP_PROVIDER=MSG91|TWILIO`.

For address autocomplete, set `RELIEVER_GOOGLE_MAPS_API_KEY` in `.env`, enable **Places API (New)** + billing in Google Cloud, and restart the backend.

For shift-posted push (Android Worker), set `RELIEVER_FCM_CREDENTIALS_PATH` (or `RELIEVER_FCM_CREDENTIALS_JSON`) to a Firebase Admin service account, add `google-services.json` under `reliever-worker/android/app/`, and restart the backend. Without FCM credentials, shift create still works and notifications are skipped.

On first run, `mvnw` downloads Maven automatically. Set `JAVA_HOME` to JDK 21 if needed:

```powershell
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"
```

- API: http://localhost:8080
- Swagger: http://localhost:8080/swagger-ui.html
- Health: http://localhost:8080/actuator/health

### Profiles

| Profile | When | Notes |
|---------|------|-------|
| `dev` (default) | Local `mvnw spring-boot:run` | In-memory OTP, weak JWT default, Redis autoconfig off |
| `docker` | `docker compose up` API service | Postgres + Redis service hostnames |
| `prod` | Real deploy | No secret defaults; Redis + real OTP provider required |
| `test` | Maven tests | Testcontainers |
## MVP API (Business)

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/api/v1/auth/otp/request` | Public | Request OTP |
| POST | `/api/v1/auth/otp/verify` | Public | Verify OTP → JWT |
| POST | `/api/v1/business/onboarding` | OWNER | Complete shop setup |
| GET | `/api/v1/business/shop` | OWNER | Get my shop |
| GET | `/api/v1/business/shifts` | OWNER | List shifts |
| POST | `/api/v1/business/shifts` | OWNER | Post shift |
| GET | `/api/v1/business/shifts/{id}/candidates` | OWNER | List interested workers |
| POST | `/api/v1/business/shifts/{id}/assign` | OWNER | Assign worker |
| POST | `/api/v1/business/shifts/{id}/complete` | OWNER | Mark completed |

## MVP API (Worker)

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET/PUT | `/api/v1/worker/profile` | WORKER | Profile |
| GET | `/api/v1/worker/jobs` | WORKER | Browse matching jobs |
| GET | `/api/v1/worker/jobs/{id}` | WORKER | Job detail |
| POST/DELETE | `/api/v1/worker/jobs/{id}/interest` | WORKER | Accept / withdraw |
| GET | `/api/v1/worker/shifts` | WORKER | My shifts |
| POST | `/api/v1/worker/device-tokens` | WORKER | Register FCM device token |
| DELETE | `/api/v1/worker/device-tokens` | WORKER | Unregister FCM device token |

## Security

- JWT required for all `/api/v1/business/**` and `/api/v1/worker/**` routes
- Role-based access: `OWNER`, `WORKER`
- OTP rate-limited via Redis (max attempts, TTL)
- Security headers (CSP, HSTS, frame deny, XSS filter)
- Secrets via environment variables — never commit `.env`
- Production profile hides stack traces and error details
- Swagger / OpenAPI disabled and blocked in `prod` (available in `dev` / `docker`)
- DEV_UI never logs the raw OTP; prod refuses DEV_UI and `expose-in-response`
- Shift attendance OTPs are short-lived shop-visible codes (plaintext in DB for display; owner-only API)

**OTP modes**

| Mode | `RELIEVER_OTP_PROVIDER` | Behavior |
|------|-------------------------|----------|
| Dev (default) | `DEV_UI` | OTP returned in API (`devOtp`) and shown in Flutter — no SMS |
| Real SMS (India) | `MSG91` | Sends via MSG91; set auth key + template id |
| Real SMS | `TWILIO` | Sends via Twilio Messages API |

Dev profile defaults: `DEV_UI` + `RELIEVER_OTP_EXPOSE_IN_RESPONSE=true`.  
Prod profile requires `MSG91` or `TWILIO` and forces `expose-in-response=false` (startup fails otherwise).

To try real SMS on your machine while using the `dev` profile:

```env
RELIEVER_OTP_PROVIDER=MSG91
RELIEVER_OTP_EXPOSE_IN_RESPONSE=false
RELIEVER_MSG91_AUTH_KEY=...
RELIEVER_MSG91_TEMPLATE_ID=...
RELIEVER_MSG91_SENDER_ID=RELVER
```

**Dev OTP:** with `DEV_UI`, the code is returned in the API response and shown in the Flutter UI. No demo users are seeded — create an account through the Business or Worker app.

## Project structure

```
com.reliever
├── config/          # Security, CORS, OpenAPI, properties
├── common/          # Shared enums, exceptions, security utilities
├── auth/            # OTP + JWT
├── shop/            # Shop onboarding
├── shift/           # Shift lifecycle
├── matching/        # Worker interest & assignment
├── notification/    # FCM device tokens + shift-posted push
└── places/          # Google Places proxy
```

## Code quality

```bash
.\mvnw.cmd checkstyle:check
.\mvnw.cmd test
.\mvnw.cmd verify
```

See [STANDARDS.md](./STANDARDS.md) and [../docs/CODE_STANDARDS.md](../docs/CODE_STANDARDS.md).

## Related docs

- [Portable deploy guide](./DEPLOY.md) — Docker + env vars (any PaaS / VM)
- [Architecture ADRs](../docs/adr/README.md)
- [Business requirements](../requirements/reliever-business.md)
- [Worker requirements](../requirements/reliever-worker.md)
