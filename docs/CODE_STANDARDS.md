# Reliever — Code standards (Backend & Frontend)

Cross-cutting quality and security expectations for all Reliever code.

## Principles

1. **Security by default** — auth, validation, and least privilege on every feature
2. **Explicit over clever** — readable code beats premature abstraction
3. **Production path from day one** — configs, migrations, tests, and error handling are not deferred
4. **Domain boundaries** — Business app, Worker app, and backend modules stay separated

---

## Backend (Java / Spring Boot)

See [reliever-backend/STANDARDS.md](../reliever-backend/STANDARDS.md) for full detail.

| Area | Standard |
|------|----------|
| Java | 21 LTS |
| Structure | Modular monolith (`auth`, `business`, `shift`, `matching`) |
| API | REST `/api/v1`, OpenAPI documented |
| Auth | JWT + OTP; role-scoped routes |
| DB | PostgreSQL + Flyway; no `ddl-auto: update` in prod |
| Secrets | Environment variables only |
| Errors | Consistent JSON error envelope |
| Tests | Integration tests with Testcontainers |
| Static analysis | Checkstyle on every build |

---

## Frontend (Flutter)

| Area | Standard |
|------|----------|
| Structure | Feature folders (`features/auth`, `features/shifts`, …) |
| State | Start with explicit state (`ChangeNotifier` / services); adopt Riverpod when complexity grows |
| API | Dedicated `ApiClient` with JWT interceptor — no raw HTTP in widgets |
| Secrets | No API keys or JWT secrets in mobile binaries; use backend-issued tokens only |
| Validation | Mirror backend rules on forms; show server validation errors |
| Security | Certificate pinning (V1+); secure storage for tokens (`flutter_secure_storage`) |
| UX | Handle loading, empty, and error states on every screen |
| Quality | `flutter analyze` clean; widget tests for critical flows |

---

## Shared

| Area | Standard |
|------|----------|
| Branching | Feature branches; small PRs |
| Docs | ADRs for architecture decisions ([docs/adr](../docs/adr/README.md)) |
| Requirements | Tracked in [requirements/](../requirements/) |
| PII | Minimize collection; mask in logs |
| Dependencies | Pin versions; review security advisories before upgrades |

---

## Revision history

| Date | Change |
|------|--------|
| 2026-07-17 | Initial backend + frontend standards |
