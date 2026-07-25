# 0009. Backend production-ready foundation

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever needs a backend that supports both mobile apps with security, maintainability, and a path to production. The team chose Java/Spring Boot as a modular monolith.

## Decision

Scaffold `reliever-backend` with:

- Java 21, Spring Boot 3.4, Maven
- Domain modules: `auth`, `business`, `shift`, `matching`
- PostgreSQL + Flyway migrations; Redis for OTP
- JWT authentication, role-based API paths (`/business`, `/worker`)
- Global exception handling, input validation, OpenAPI, Actuator
- Checkstyle; integration tests with Testcontainers
- Docker Compose for local PostgreSQL and Redis
- Documented standards in `STANDARDS.md` and `docs/CODE_STANDARDS.md`

MVP Business APIs: OTP auth, onboarding, shift CRUD, candidates, assign, complete.

## Consequences

### Positive

- Production-oriented baseline from first commit
- Clear module boundaries for future extraction
- Mobile apps can replace mock data with real APIs

### Negative

- Requires Docker locally for Postgres/Redis
- OTP SMS provider still to be integrated (dev logs OTP)

### Neutral

- Worker APIs and payment module deferred to next iterations
