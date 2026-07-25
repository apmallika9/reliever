# 0005. Backend domain boundaries

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever's backend spans identity, shops, shifts, matching, notifications, trust, and payments. Without defined boundaries, a monolith becomes a tangled codebase that is hard to scale or split later.

## Decision

Organize the backend into the following **logical modules**. Implement as packages in the modular monolith; extract to services when ADR 0004 criteria are met.

| Module | Responsibility |
|--------|----------------|
| **User / Auth** | Registration, login, roles (`OWNER`, `WORKER`), profile, verification status |
| **Business** | Business profile (venue), type (grocery, pharmacy, bakery, etc.), location, preferences. Package: `com.reliever.business`. |
| **Job / Shift** | Create request, lifecycle, assignment, attendance hooks |
| **Matching** | Geo, category, skills, availability, ranking (top-N for owner selection) |
| **Notification** | Push (FCM/APNs), SMS fallback, urgency / emergency broadcasts |
| **Rating / Trust** | Reviews, completion history, reliability scores |
| **Payment** (phase 2+) | Per-shift fees, subscriptions, worker payouts, invoices |

**API access:**

- Single API surface behind a gateway.
- **Role-scoped endpoints** for Business vs Worker apps.
- One identity system; different permissions and payloads per role.

## Consequences

### Positive

- Clear ownership and test boundaries per domain.
- Modules map cleanly to future microservices if extracted.
- Mobile apps stay thin; business logic lives server-side.

### Negative

- Requires discipline to avoid cross-module coupling and shared-table shortcuts.

### Neutral

- Payment module is intentionally deferred to phase 2; other modules must not assume payment is always available.
