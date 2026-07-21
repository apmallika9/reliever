# 0000. Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever is a two-sided marketplace for on-demand local shift staffing. Technology and structural choices will accumulate as the product evolves. We need a durable, auditable record of *why* decisions were made — not only *what* was chosen.

## Decision

We will document significant architecture decisions as **Architecture Decision Records (ADRs)** in `docs/adr/`.

Each ADR follows this structure:

- **Title** — short noun phrase
- **Status** — Proposed | Accepted | Deprecated | Superseded
- **Context** — forces at play, problem statement
- **Decision** — what we chose
- **Consequences** — positive, negative, and neutral follow-on effects

ADRs are numbered sequentially (`0001`, `0002`, …). When a decision changes, add a new ADR that supersedes the old one rather than rewriting history.

## Consequences

### Positive

- Future contributors understand rationale without re-debating settled choices.
- Superseded decisions remain traceable.
- Onboarding is faster with a single index in [README.md](./README.md).

### Negative

- Small overhead to write and maintain ADRs when decisions change.

### Neutral

- [ARCHITECTURE.md](../ARCHITECTURE.md) serves as a high-level index and diagram; ADRs hold the detailed decisions.
