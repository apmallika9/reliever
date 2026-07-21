# 0006. Data and infrastructure stack

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever needs persistent storage, caching, async job processing, mobile push, and geo queries. Infrastructure choices affect matching latency, notification reliability, and operational cost at pilot scale.

## Decision

Adopt the following stack:

| Concern | Choice | Notes |
|---------|--------|--------|
| Primary database | **PostgreSQL** | Relational data; geo via PostGIS or indexed lat/lng |
| Cache / ephemeral state | **Redis** | Sessions, rate limits, short-lived job locks, hot reads |
| Messaging | **Kafka or RabbitMQ** | Async pipeline: job posted → match → notify (broker TBD — see ADR index) |
| API gateway | **Spring Cloud Gateway** | Central routing when multi-service or multi-client |
| Mobile auth tokens | **JWT** (or OAuth2) | Stateless tokens for mobile clients |
| Push | **FCM** (Android), **APNs** (iOS) | Time-sensitive matching and assignment |
| Maps / geo | Google Maps or Mapbox | Worker navigation; distance in matching (provider TBD) |

**Real-time:**

- Push notifications are the primary real-time channel.
- WebSocket or SSE optional later for live status (e.g. worker en route).

## Consequences

### Positive

- PostgreSQL + Redis is a proven, well-understood pairing for marketplaces.
- Async messaging decouples posting from matching and notification bursts.
- FCM/APNs are standard for mobile alert reliability.

### Negative

- Operating Kafka adds ops complexity vs RabbitMQ; choice still open.
- PostGIS or geo indexing must be designed early for matching performance.

### Neutral

- Message broker and maps provider will be finalized in separate ADRs when trade-offs are evaluated.
