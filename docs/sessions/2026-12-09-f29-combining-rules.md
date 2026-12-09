---
date: 2026-12-09
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - shared 0.39.0 in both apps, Apple Health read and combining rules
---

### Completed
- The owner tagged SleepGuardShared 0.39.0. SleepGuard and SleepGuardUIKitWay bumped to it; tests pass in both; both feature branches pushed.
- F29-T5 (SleepGuardShared): `ApneaSigns` rules and `ApneaSignsReport` in SleepCore; `HealthKitBreathing` in SleepHealthKit.
- Dawn's highlight: a blue, `#3B6FD4` (owner chose blue over rust). Set in F16's brand task.

### Technical Details
- Rules and values: the F29 tracker, "Combining rules (F29-T5)". ADR 0013 has a short section.
- `HealthKitBreathing` reads `appleSleepingBreathingDisturbances` (classified with `HKAppleSleepingBreathingDisturbancesClassification(classifying:)`) and `sleepApneaEvent`, iOS 18 only, read only, with its own permission request so current users aren't asked again.
- Nights from another `BreathingPauseFinder.version` are left out, so two versions never mix.
- The UIKitWay `sessionDetail` snapshot failed once while both apps' tests shared the simulator; images identical; passed alone.

### Files Changed (SleepGuardShared)
| File | What Changed |
|------|--------------|
| `Sources/SleepCore/Breathing/ApneaSigns.swift` | new: the rules |
| `Sources/SleepCore/Breathing/ApneaSignsReport.swift` | new: report, outcome, signs, coverage, Apple input values |
| `Sources/SleepHealthKit/HealthKitBreathing.swift` | new: Apple Health read |
| `Tests/SleepCoreTests/ApneaSignsTests.swift` | new: 15 tests |
| `Tests/SleepHealthKitTests/HealthKitBreathingTests.swift` | new: 2 tests |

### Files Changed (SleepGuard)
| File | What Changed |
|------|--------------|
| `Packages/*/Package.swift`, project, `Package.resolved` | SleepGuardShared 0.39.0 |
| `docs/trackers/f29-apnea-signs.md` | T5 done, combining rules, Dawn colour |
| `docs/FeatureTracker.md` | 5/8, activity, currently active T6 |
| `docs/adr/0013-apnea-signs.md` | Combining rules section |

### Architecture Decisions
- Apple's data is read when the report opens, never stored. Missing data never reads as "no signs".

### Build Status
- Shared: 334 macOS tests, 85 iOS kit and strings tests pass. SleepGuard: all package tests pass, app builds. UIKitWay: all lanes pass for four brands.

### Suggested Branch
`feature/f29/t5-apnea-signs-rules` (Shared), `feature/f29/t5-docs` (SleepGuard)

### Suggested Commit
`F29-T5 — Apple Health read and combining rules`
- Shared rules and HealthKit read, tests
- Trackers, ADR note, session

### Changes done
- Committed and merged into the feature branches; Shared pushed.

### Next Session
- F29-T6: segmented sheet, "What is sleep apnea?" page, result block, report, placement animation, with screenshots for the owner.
- F16-T2: report use case on `HealthAccessPort` with `HealthKitBreathing`.

### Open Questions
- The 10 pauses per hour limit is from the sleep-lab patients it was picked on; it needs other data before release.
