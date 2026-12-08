---
date: 2026-12-08
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - pause finder and sleep-lab test
---

### Completed
- F29-T1: ADR 0013 and the tracker.
- F29-T2 (SleepGuardShared): finds pauses in breathing sound, live, from one level per sample.
- F29-T3 (SleepGuardShared), first half: the finder tested on sleep-lab recordings. It meets the bar. The phone night is still to do.
- F29-T3: Debug builds keep raw recordings past the storage limits and share them on nights with clips. The first phone night was lost without this.

### Technical Details
- The level is the 1-4 kHz band. Breathing counts as heard while regular breaths stand out from the room's recent noise.
- A pause is 10-120 s near the room's noise, after at least 3 breaths and before a clearly louder return. A microphone gap over 1 s starts over.
- Check patients: 387 pauses, 90% right (chance 48%), 27% of marked events caught, rank correlation 0.75. The breakdown is in the tracker.

### Files Changed
| File | Lines | What Changed |
|------|-------|--------------|
| `docs/adr/0013-apnea-signs.md` | new | What the feature may claim; T3 result; gasps dropped |
| `docs/trackers/f29-apnea-signs.md` | new | Tasks, sleep-lab result, what waits on the owner |
| `docs/FeatureTracker.md` | edited | F29 row, activity log, currently active |
| `Packages/Services/Sources/Services/StorageLimitEnforcer.swift` | +7 | Debug: no limits while raw recording is on |
| `Packages/Services/Tests/StorageLimitEnforcerTests.swift` | +22 | The limits with raw recording on and off |
| `Packages/Features/Sources/Recordings/Views/SessionDetailLoadedView.swift` | +11/-1 | Debug: share button whenever a raw recording exists |
| Shared `Sources/SleepCore/Breathing/` | new | `NightBreathing`, `BreathingPauseFinder`, `BreathingLevelMeter` |
| Shared `Sources/SleepCore/Audio/Biquad.swift` | moved | Out of `SnoreLevelMeter.swift` |
| Shared `Sources/SleepAudioKit/Capture/` | edited | `CaptureSample.breathingDB`, measured only with `measuresBreathing` |
| Shared `Tests/` | new, edited | `BreathingPauseFinderTests`, one `CaptureEngineTests` case |
| Shared `scripts/check-breathing-pauses.sh`, `scripts/breathing-check/` | new | The repeatable sleep-lab test |
| Shared `README.md` | +1 | How to run it |

### Architecture Decisions
- **Keep the result, not the audio**: no new file type in either app. Old nights can't be analysed again.
- **Settings committed before the check patients were evaluated**: otherwise the result would be as optimistic as the tuning one.
- **Chance reported beside the result**: in severe patients, marked events fill so much of the time that random pauses are often right.
- **Gasps dropped**: Apple's classifier rarely hears them.

### Build Status
- Shared tests passed in F29-T2, with detection fixtures unchanged. T3 adds only scripts and docs there.
- SleepGuard: **BUILD SUCCEEDED**, 72 Services tests passed. The share button hasn't been tried on a phone yet.

### Suggested Branch
`feature/f29/t3-pause-check` and `feature/f29/t3-raw-recording` (merged into `feature/f29-apnea-signs`)

### Suggested Commit
`F29-T3 — Sleep-lab result of the pause finder`, `F29-T3 — Debug: keep and share raw recordings`

### Changes done
- ADR 0013 and the trackers carry the result and its limits.

### Next Session
- F29-T3: measure how much breathing an iPhone heard in the owner's night.
- F29-T4 only after the owner decides.

### Open Questions
- Continue with the pause sign, or with Apple Watch data only?
- Which data sets the limit for "enough pauses"? The 10 an hour in the tracker was picked after seeing the check patients.
