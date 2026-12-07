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
| F28-T2 | Snore segmenter and test generator | Logic | Done | T1 | Shared | 2026-12-07 | 2026-12-07 |
| F28-T3 | Clip reader and accuracy check | Audio | Done | T2 | Shared | 2026-12-07 | 2026-12-07 |
| F28-T4 | Stored measurements, opt-in preference | Model | Done | T3 | Shared | 2026-12-07 | 2026-12-07 |
| F28-T5 | Report engine | Logic | Done | T4 | Shared | 2026-12-07 | 2026-12-07 |
| F28-T6 | `.pen` design | Design | Done | T5 | SleepGuard | 2026-12-07 | 2026-12-07 |
| F28-T7 | Strings, card and sheet content | UI | Done | T6, design review | Shared | 2026-12-07 | 2026-12-07 |
| F28-T8 | Adopt the shared release, measuring service, flag | Service | Done | T7, release tag | SleepGuard | 2026-12-07 | 2026-12-07 |
| F28-T9 | Screen, navigation, Settings row, feature doc | UI | Done | T8 | SleepGuard | 2026-12-07 | 2026-12-07 |

## Waiting on the owner

- Recorded clips, with consent, to label (none available as of 2026-12-07). Until then the rhythm finding stays off.
- A tag on the shared feature branch for the chart fix (0.38.1), once SleepGuardUIKitWay is connected.
- **Before release:** a legal review of the wording; first-run time, battery and an interrupter night on a phone.

## Notes

- F28-T1: §4.2 and §16.3 of `docs/snore-detection-algorithm.md` called the 10 s event gap a clinical apnea boundary. It is a debounce. Corrected, with what a burst really is. The doc's older type names (`SnoreDetector`, `FFTAnalyzer`, …) are also out of date and were left.
- F28-T2: a snore starts at half the clip's contrast over the noise floor, and at least 6 dB. A fixed 6 dB merged neighbouring snores in the recorded levels (182 s of runs over 4 s in `sparse-snores`, against 34 s).
- F28-T3: `sh scripts/check-snore-accuracy.sh <folder>` (shared repo) scores the segmenter against labelled clips. Not run on real clips yet, so **how well it finds real snoring is unknown**.
- F28-T4: a store written by 0.37.0 opens with the two new properties (a test on macOS; check it on a simulator in T8).
- F28-T5: `SnoringPatterns.includesRhythm` is `false` until that check passes. Rhythm is the only finding that needs clips measured, so while it is off the apps measure nothing.
- F28-T5: snoring's share is of the time recorded, with every pause left out. The score counts melody pauses where snoring resumed, so the two numbers can differ.
- F28-T6: Pen upgraded the `.pen` format from 2.11 to 2.22 on save. The existing 1,178 nodes are all there; only icon and stroke fields were renamed.
- F28-T6: the design adds a bar per night, which the plan didn't have. The report value needs each night's share for it (T7).
- F28-T6 review (owner, 2026-12-07): layout approved. Background colours come from the theme in code, not the `.pen` file, which is outdated. In SleepGuardUIKitWay only the SleepGuard brand gets the feature.
- F28-T7: the report lists each usable night's share for the bar per night. With no snoring detected there is no chart, and the headline adds that the phone only didn't pick any up.
- F28-T7: a test in the shared repo rejects words such as "apnea", "risk" and "normal" in the feature's strings.
- F28-T8: the storage limits could delete the clip being recorded if they ran during a night (nothing names it yet). They now skip while recording.
- F28-T9: checked on a simulator: flag off and on, intro, on, report, off, too few nights, the Settings switch after a relaunch, and a 0.37.0 store opening. Not checked on a phone.
- F28-T9: bars were scaled to the highest night, so nights of 1% and 4% looked very different next to "Similar from night to night". Fixed in the shared repo, unreleased.
