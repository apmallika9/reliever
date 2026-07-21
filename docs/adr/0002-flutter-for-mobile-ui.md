# 0002. Flutter for mobile UI

- **Status:** Accepted
- **Date:** 2026-07-17

## Context

Reliever requires responsive mobile clients for Android and iOS with maps, push notifications, and time-sensitive job updates. We need a framework that supports two app variants (Business and Worker) without maintaining fully separate native codebases.

## Decision

Use **Flutter** as the primary mobile UI framework.

| Criterion | Choice |
|-----------|--------|
| Framework | Flutter |
| Alternatives | React Native (Expo) if team is JS/TS-first; native Kotlin + Swift only if platform-specific polish outweighs delivery speed |

**Deferred:** Admin / ops dashboard as a separate web app (React or Angular) — not part of mobile v1.

**Rejected for v1:** PWA or mobile web as the primary client — push reliability and background alerts are critical for urgent staffing.

## Consequences

### Positive

- Single codebase for Android and iOS; efficient maintenance of two app flavors.
- Strong support for maps, push, and responsive layouts.
- Mature tooling and stable release cadence.

### Negative

- Team must adopt Dart/Flutter if not already proficient.
- Some platform-native behaviors may require platform channels.

### Neutral

- Final sign-off may be revisited if team composition strongly favors JavaScript; would require a new ADR superseding this one.
