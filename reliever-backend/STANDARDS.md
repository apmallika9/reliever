# Backend code standards

## Architecture

- **Modular monolith** — domain packages (`auth`, `shop`, `shift`, `matching`) with clear boundaries
- **Layering per module:** `api` → `service` → `repository` → `domain`
- **DTOs at API boundary** — never expose JPA entities in controllers
- **Cross-module access** via service interfaces only (no repository calls across modules except shared read patterns)

## Security

- Authenticate with JWT; no server-side sessions
- Enforce authorization at HTTP (`SecurityFilterChain`) and service layer (ownership checks)
- Validate all inputs with Jakarta Bean Validation (`@Valid`)
- Store secrets in environment variables; rotate JWT secret in production
- Log auth events without PII (mask phone numbers)
- Use parameterized queries (JPA) — no string-concatenated SQL

## Error handling

- Throw `ApiException` for business errors with HTTP status + machine-readable `code`
- `GlobalExceptionHandler` returns consistent `ErrorResponse` JSON
- Never return stack traces to clients in production

## Database

- Schema changes **only** via Flyway migrations (`V{n}__description.sql`)
- `ddl-auto: validate` in all environments
- UUID primary keys
- Audit columns (`created_at`, `updated_at`) on all business tables

## Testing

- Integration tests for auth and critical business flows
- Testcontainers for PostgreSQL in CI/local test profile
- No tests that depend on production credentials

## Logging

- SLF4J at INFO in production, DEBUG for `com.reliever` in dev
- Structured, actionable messages; no OTP in production logs

## API conventions

- Base path: `/api/v1`
- Business routes: `/api/v1/business/**` (requires `ROLE_OWNER`)
- Worker routes: `/api/v1/worker/**` (requires `ROLE_WORKER`)
- JSON field names: `camelCase`
- Dates: ISO-8601 (`LocalDate`, `LocalTime`, `Instant`)
