# Reliever — Architecture Overview

High-level system view. Detailed decisions and rationale are in **[Architecture Decision Records (ADR)](./adr/README.md)**.

**Product context:** On-demand staffing for local businesses — last-minute shift replacements, not general hiring. See [req.txt](../req.txt).

---

## Decision index

| Area | ADR |
|------|-----|
| ADR process | [0000](./adr/0000-record-architecture-decisions.md) |
| Two mobile apps | [0001](./adr/0001-two-separate-mobile-apps.md) |
| Flutter | [0002](./adr/0002-flutter-for-mobile-ui.md) |
| Java / Spring Boot | [0003](./adr/0003-java-spring-boot-backend.md) |
| Modular monolith first | [0004](./adr/0004-modular-monolith-first.md) |
| Domain boundaries | [0005](./adr/0005-backend-domain-boundaries.md) |
| Data & infrastructure | [0006](./adr/0006-data-and-infrastructure-stack.md) |
| Matching model | [0007](./adr/0007-matching-and-assignment-model.md) |
| Rollout phasing | [0008](./adr/0008-rollout-phasing-strategy.md) |

---

## System diagram

```
┌─────────────────────┐     ┌─────────────────────┐
│  Reliever Business  │     │   Reliever Worker   │
│      (Flutter)      │     │      (Flutter)      │
└──────────┬──────────┘     └──────────┬──────────┘
           │                             │
           └─────────────┬───────────────┘
                         │
              ┌──────────▼──────────┐
              │   API Gateway       │
              │   Spring Boot       │
              └──────────┬──────────┘
                         │
    ┌────────────────────┼────────────────────┐
    │                    │                    │
 User/Auth          Job/Matching        Notification
 Shop/Catalog       Rating/Trust        Payment (later)
    │                    │                    │
    └────────────────────┼────────────────────┘
                         │
              ┌──────────▼──────────┐
              │ PostgreSQL + Redis  │
              │ Message queue       │
              └─────────────────────┘
```

---

## Stack summary

| Layer | Choice |
|-------|--------|
| Mobile | Flutter — two apps, one monorepo ([ADR 0001](./adr/0001-two-separate-mobile-apps.md), [ADR 0002](./adr/0002-flutter-for-mobile-ui.md)) |
| Backend | Java, Spring Boot, modular monolith ([ADR 0003](./adr/0003-java-spring-boot-backend.md), [ADR 0004](./adr/0004-modular-monolith-first.md)) |
| Database | PostgreSQL |
| Cache | Redis |
| Messaging | Kafka or RabbitMQ (TBD) |
| Push | FCM, APNs |

Open items are tracked in [adr/README.md](./adr/README.md#proposed-not-yet-accepted).
