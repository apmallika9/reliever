# 0001. Two separate mobile apps (Business and Worker)

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever serves two distinct personas:

- **Shop owners** — post urgent shifts, review matched workers, track attendance, pay.
- **Workers** — receive notifications, accept/decline, navigate, track earnings.

These users have different goals, workflows, notification needs, and app-store expectations. We must decide whether to ship one app with role switching or two dedicated apps.

## Decision

Ship **two separate mobile applications**:

| App | Audience | Primary responsibilities |
|-----|----------|---------------------------|
| **Reliever Business** | Shop owners / managers | Post shifts, manage workers, attendance, payments, invoices |
| **Reliever Worker** | Shift workers | Notifications, accept/decline, navigation, earnings, ratings, availability |

Implement both from **one mobile monorepo** with two app targets (e.g. Flutter flavors or React Native workspaces):

- **Shared:** API client, auth, models, design tokens, common widgets
- **Separate:** navigation, screens, notification handling, store listings

**Exception (MVP only):** A single app with role selection at login is acceptable for short-term validation. Split into two apps before scaling beyond the pilot.

## Consequences

### Positive

- Focused UX and onboarding per persona.
- Correct notification targeting (owners vs workers).
- Independent release cadence and app-store positioning.
- Aligns with marketplace precedent (Uber Rider/Driver, delivery partner apps).

### Negative

- Two store listings, two release pipelines, and two sets of store assets to maintain.
- Users who are both owner and worker (rare) need two installs.

### Neutral

- Backend remains a single platform with role-scoped APIs; no duplicate server-side logic.
