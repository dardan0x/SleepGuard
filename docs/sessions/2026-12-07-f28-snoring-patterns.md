---
date: 2026-12-07
feature: F28
branch: feature/f28-snoring-patterns
title: Snoring Patterns — research, shared engine and design
---

### Completed
- F28-T1: ADR 0012 and tracker. The detection doc no longer calls the 10 s debounce a clinical boundary.
- F28-T2 (shared): `SnoreSegmenter` finds single snores in a clip's loudness.
- F28-T3 (shared): `ClipSnores` reads a clip; `check-snore-accuracy.sh` scores it against labelled clips.
- F28-T4 (shared): measurements stored on the event record; the opt-in preference.
- F28-T5 (shared): `SnoringPatterns` makes the report.
- F28-T6: the design, waiting for review.

### Technical Details
- Levels: 80 Hz–1 kHz energy every 0.05 s. Noise floor: the 10th percentile of the whole clip. A snore lasts 0.3–4 s.
- Report: the last 30 days, at least 5 nights with 4 recorded hours. Medians and quartiles across nights.

### Files Changed
| File | Lines | What Changed |
|------|-------|--------------|
| `docs/adr/0012-snoring-patterns-boundary.md` | new | What the feature says and never says |
| `docs/snore-detection-algorithm.md` | edited | §4.2, §14.3, §16.3 and the glossary |
| `docs/trackers/f28-snoring-patterns.md`, `docs/FeatureTracker.md` | new, edited | Progress |
| `designs/SleepGuard.pen`, `designs/screenshots/snoring-patterns.png` | edited, new | Four screens |
| Shared `SleepCore/Audio`, `SleepCore/Patterns` | new | Segmenter, level meter, measurement, report |
| Shared `SleepAudioKit/Analysis/ClipSnores.swift` | new | Clip reader |
| Shared `SleepStore`, `SleepSettings`, `SleepCore/Settings` | edited, new | Measurements, preference |

### Architecture Decisions
- **No apnea output** (ADR 0012): the audio can't support it, and it would be a medical device claim.
- **Nothing is measured while rhythm is off**: no other finding uses the clips.

### Build Status
- Shared package tests pass for the changed modules. No app code has changed yet.

### Suggested Branch
`feature/f28/t6-design`

### Suggested Commit
`F28-T6 — Snoring Patterns design`

### Changes done
- See Completed.

### Next Session
- F28-T7: strings, card and sheet content in the shared repo, after the design review.

### Open Questions
- Labelled recordings for the accuracy check (the same kind F23-T6 waits for).
- Which SleepGuardUIKitWay brands get the feature.
- Legal review of the wording before release.
- Notion wasn't updated: its connector isn't signed in.
