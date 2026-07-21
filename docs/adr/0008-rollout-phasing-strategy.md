# 0008. Rollout phasing strategy

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever is a two-sided marketplace with a chicken-and-egg problem: shops need workers, workers need jobs. Building a full platform before validating demand risks months of engineering without proven repeat usage.

## Decision

Roll out in **phased stages**:

| Phase | Client | Backend | Goal |
|-------|--------|---------|------|
| **0 — Validation** | WhatsApp + forms | Manual / spreadsheets | Prove demand and match speed |
| **1 — MVP** | One mobile app or web; then Worker **or** Business app first | Modular monolith, minimal modules | Close loop in one locality |
| **2 — V1** | Reliever Business + Reliever Worker | Auth, Job, Matching, Notification, Rating | Repeatable marketplace without manual ops |
| **3 — Scale** | Feature depth per app | Extract services, payments, analytics | Multi-area, multi-category |

**Pilot constraints:** Start with **one locality** and **one business category** (e.g. Whitefield, grocery stores).

**Supply seeding:** In pilot, build the **Worker app slightly ahead** of the Business app to accumulate supply, then enable owners to post and confirm.

## Consequences

### Positive

- Validates marketplace mechanics before heavy mobile investment.
- Reduces wasted build on unused features.
- Hyper-local launch keeps matching and ops manageable.

### Negative

- Phase 0–1 may rely on manual coordination — not scalable long term.
- Temporary single-app MVP diverges from ADR 0001 until split is completed.

### Neutral

- Success metrics (shops, workers, completed shifts, paid usage) gate progression to the next phase.
