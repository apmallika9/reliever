# Architecture Decision Records (ADR)

Decisions about Reliever's architecture are recorded here. Product vision and workflows live in [req.txt](../../req.txt). A system overview diagram is in [ARCHITECTURE.md](../ARCHITECTURE.md).

## Format

Each ADR includes **Status**, **Context**, **Decision**, and **Consequences**. See [0000](./0000-record-architecture-decisions.md).

When reversing or replacing a decision, add a new ADR and mark the old one **Superseded by ADR-NNNN**.

## Index

| ADR | Title | Status |
|-----|-------|--------|
| [0000](./0000-record-architecture-decisions.md) | Record architecture decisions | Accepted |
| [0001](./0001-two-separate-mobile-apps.md) | Two separate mobile apps (Business and Worker) | Accepted |
| [0002](./0002-flutter-for-mobile-ui.md) | Flutter for mobile UI | Accepted |
| [0003](./0003-java-spring-boot-backend.md) | Java and Spring Boot for backend | Accepted |
| [0004](./0004-modular-monolith-first.md) | Modular monolith first, microservices later | Accepted |
| [0005](./0005-backend-domain-boundaries.md) | Backend domain boundaries | Accepted |
| [0006](./0006-data-and-infrastructure-stack.md) | Data and infrastructure stack | Accepted |
| [0007](./0007-matching-and-assignment-model.md) | Matching and assignment model (no bidding in v1) | Accepted |
| [0008](./0008-rollout-phasing-strategy.md) | Rollout phasing strategy | Accepted |
| [0009](./0009-backend-production-foundation.md) | Backend production-ready foundation | Accepted |
| [0010](./0010-object-storage-s3-compatible.md) | Object storage for user uploads (S3-compatible) | Accepted |

## Proposed (not yet accepted)

| Topic | Options | Notes |
|-------|---------|--------|
| Message broker | Kafka vs RabbitMQ | Pending ADR |
| Maps provider | Google Maps vs Mapbox | Pending ADR (Google in use; ADR optional) |
| Payment provider | Razorpay / others (India) | Phase 2; pending ADR |
| KYC / verification vendor | TBD | Phase 2; pending ADR |

When a proposed item is decided, add `0009-…md` (or next number) with status **Accepted** and update this index.
