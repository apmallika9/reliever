# 0003. Java and Spring Boot for backend

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

The backend must support authentication, transactional job workflows, geo-based matching, notifications, and future payment integrations. The team plans to use Java and is considering microservices from the start.

## Decision

Build the backend with **Java** and **Spring Boot**.

| Layer | Choice |
|-------|--------|
| Language | Java |
| Framework | Spring Boot |
| Security | Spring Security with JWT (or OAuth2) for mobile clients |

Use the Spring ecosystem for API gateway (Spring Cloud Gateway), messaging integration, and observability as the system grows.

## Consequences

### Positive

- Strong fit for enterprise-grade auth, transactions, and third-party integrations.
- Large ecosystem, hiring pool, and long-term maintainability.
- Aligns with stated team preference and architect experience.

### Negative

- Heavier runtime footprint than some alternatives (Node, Go) for very small MVPs.
- Microservices temptation can lead to premature complexity if not gated (see ADR 0004).

### Neutral

- Mobile and admin clients consume HTTP/JSON APIs; backend language is opaque to clients.
