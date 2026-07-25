# 0004. Modular monolith first, microservices later

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Microservices were considered for Reliever from day one. At launch, traffic, team size, and operational maturity will be limited. Deploying many services early increases cost and slows iteration without clear benefit.

## Decision

Start with a **modular monolith** — one deployable Spring Boot application with **clear domain packages/modules**. Extract services into independently deployable microservices only when justified.

**Extract when:**

- Sustained traffic requires independent scaling (e.g. matching or notifications).
- Team size supports separate ownership and deployment pipelines.
- A module has clearly different availability or release requirements.

**Do not** split on day one for architectural purity alone.

## Consequences

### Positive

- Faster MVP delivery and simpler local development and deployment.
- Domain boundaries are still enforced in code, easing future extraction.
- Lower infrastructure and ops burden during pilot and early growth.

### Negative

- Risk of boundaries eroding if modules share databases or call across layers carelessly.
- Future extraction requires deliberate refactoring and data migration.

### Neutral

- Target logical services (Auth, Business, Job, Matching, Notification, Rating, Payment) are documented in ADR 0005 regardless of deployment topology.
