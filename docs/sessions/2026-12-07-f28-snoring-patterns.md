---
date: 2026-12-07
feature: F28
branch: feature/f28-snoring-patterns
title: Snoring Patterns — from research to both screens
---

### Completed
- F28-T1: ADR 0012 and tracker. The detection doc no longer calls the 10 s debounce a clinical boundary.
- F28-T2 (shared): `SnoreSegmenter` finds single snores in a clip's loudness.
- F28-T3 (shared): `ClipSnores` reads a clip; `check-snore-accuracy.sh` scores it against labelled clips.
- F28-T4 (shared): measurements stored on the event record; the opt-in preference.
- F28-T5 (shared): `SnoringPatterns` makes the report.
- F28-T6: the design, reviewed. Background colours come from the theme in code, not the `.pen` file.
- F28-T7 (shared): strings, card, sheet content and the Settings switch.
- F28-T8: shared 0.38.0, `SnoreMeasurer`, the flag and the switch.
- F28-T9: the sheet, the dashboard card and the Settings switch.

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
| Shared `SleepGuardContentKit/Patterns`, `SnoringPatternsContentGallery.swift` | new | Card and sheet |
| Shared `SleepGuardContentKit/Settings`, `SleepStrings` | edited | Optional switch, strings |
| `Packages/Services` (`SnoreMeasurer`, `SessionCommitter`, `StorageLimitEnforcer`) | new, edited | Measuring; no cleanup while recording |
| `Packages/Features`, `Packages/Routing`, `SleepGuard/Tabs` | edited, new | Sheet, card, switch |
| `Packages/Models`, `Packages/Config` | edited | Flag, preference |
| Shared `SleepStore`, `SleepSettings`, `SleepCore/Settings` | edited, new | Measurements, preference |

### Architecture Decisions
- **No apnea output** (ADR 0012): the audio can't support it, and it would be a medical device claim.
- **Nothing is measured while rhythm is off**: no other finding uses the clips.

### Build Status
- Shared tests pass (305 on macOS, 82 on the simulator). Two simulator runs didn't exit; a repeat did. Cause unknown.
- Against the unreleased shared code: SleepGuard builds, and the in-app tests of all four SleepGuardUIKitWay brands pass. 
- On 0.38.1: every package's tests pass and the app builds and runs (checked on a simulator, not a phone).

### Suggested Branch
`feature/f28/t9-screen`

### Suggested Commit
`F28-T9 — Snoring Patterns screen`

### Changes done
- See Completed.

### Next Session
- The owner merges the feature branches: SleepGuardShared first, then the apps.
- Phone checks and the wording review.

### Open Questions
- Labelled recordings for the accuracy check (the same kind F23-T6 waits for).
- Legal review of the wording before release.
- Notion wasn't updated: its connector isn't signed in.
