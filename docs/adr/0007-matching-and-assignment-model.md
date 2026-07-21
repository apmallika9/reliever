# 0007. Matching and assignment model (no bidding in v1)

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Product design defines how owners and workers interact: pay is set by the owner, workers accept or decline, and quality matters more than speed alone. Competing approaches include first-accept-wins, open bidding, and owner-selected top matches.

Bidding risks a race to the bottom, lower quality, and worker dissatisfaction — patterns seen on some freelance marketplaces.

## Decision

Implement the following **product rules in system design**:

| Rule | Architectural behavior |
|------|-------------------------|
| Owner sets pay | Fixed offer on job post; no bidding engine in v1 |
| No acceptance → optional raise | Workflow to increase offer after timeout (e.g. 15 minutes) |
| Owner selects worker | Matching returns **ranked top-N** candidates; owner confirms assignment — not pure first-accept-wins |
| Emergency / urgent shifts | Priority queue, geo-filtered notify to available workers, optional payout boost, countdown |
| Workers free; businesses pay | Billing and subscription logic on Business side only |
| Hyper-local launch | Matching and notifications **region-scoped** from day one (locality + category) |

**Rejected for v1:** Worker bidding on posted shifts.

## Consequences

### Positive

- Protects worker earnings and platform quality reputation.
- Matching service has a clear contract: rank by distance, category, skills, availability, ratings.
- Owner confidence via choice among top candidates.

### Negative

- Slightly slower assignment than first-accept-wins (owner must confirm).
- “Increase offer” workflow adds state machine complexity on Job module.

### Neutral

- Bidding may be reconsidered in a future ADR if market feedback strongly demands it; default remains accept/decline only.
