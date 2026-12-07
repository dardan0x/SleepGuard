# F28 — Snoring Patterns

> Auto-updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | In Progress |
| **Priority** | P1 |
| **Version** | App version 2 (the owner decides the release) |
| **Blocked By** | — |
| **Started** | 2026-12-07 |
| **Completed** | — |
| **Feature Doc** | — |

## Summary

An opt-in report over several nights: how often and how much snoring was detected, how similar the nights are, and the rhythm of the snores. It describes sounds and never assesses sleep apnea ([ADR 0012](../adr/0012-snoring-patterns-boundary.md)). The measuring, rules, storage, text and screen content live in SleepGuardShared, so SleepGuardUIKitWay ships it too (its F15).

**Branches:** `feature/f28-snoring-patterns` in SleepGuard and SleepGuardShared. Task branches are merged into it locally. The owner merges it into `main` or the version 2 release branch.

## Tasks

| ID | Task | Type | Status | Depends On | Repo | Started | Completed |
|----|------|------|--------|------------|------|---------|-----------|
| F28-T1 | Boundary ADR, tracker, detection doc corrections | Docs | Done | — | SleepGuard | 2026-12-07 | 2026-12-07 |
| F28-T2 | Snore segmenter and test generator | Logic | Backlog | T1 | Shared | — | — |
| F28-T3 | Clip reader and accuracy check | Audio | Backlog | T2 | Shared | — | — |
| F28-T4 | Stored measurements, opt-in preference | Model | Backlog | T3 | Shared | — | — |
| F28-T5 | Report engine | Logic | Backlog | T4 | Shared | — | — |
| F28-T6 | `.pen` design | Design | Backlog | T5 | SleepGuard | — | — |
| F28-T7 | Strings, card and sheet content | UI | Backlog | T6, design review | Shared | — | — |
| F28-T8 | Adopt the shared release, measuring service, flag | Service | Backlog | T7, release tag | SleepGuard | — | — |
| F28-T9 | Screen, navigation, Settings row, feature doc | UI | Backlog | T8 | SleepGuard | — | — |

## Waiting on the owner

- **T3:** recorded clips, with consent, to label. Without them the rhythm finding stays off.
- **After T6:** design review.
- **After T7:** a tag on the shared feature branch (next: 0.38.0).
- **Before release:** a legal review of the wording; first-run time, battery and an interrupter night on a phone.

## Notes

- F28-T1: §4.2 and §16.3 of `docs/snore-detection-algorithm.md` called the 10 s event gap a clinical apnea boundary. It is a debounce. Corrected, with what a burst really is. The doc's older type names (`SnoreDetector`, `FFTAnalyzer`, …) are also out of date and were left.
