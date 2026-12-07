# Feature: F28 — Snoring Patterns

## Status: Done (remote flag off until the wording is reviewed)
## Completed: 2026-12-07

## Summary

An opt-in report on what the last 30 days' nights have in common: how often snoring was recorded, how much of the night it filled, whether nights are alike, and whether it is changing. It describes sounds and gives no score, risk level or diagnosis ([ADR 0012](../adr/0012-snoring-patterns-boundary.md)). Everything is computed on the phone.

## Files

| File | Purpose |
|------|---------|
| Shared `SleepCore/Patterns/` | `SnoringPatterns` (the rules), `SnoringPatternReport`, `MeasuredNight` |
| Shared `SleepCore/Audio/SnoreSegmenter.swift`, `SleepAudioKit/Analysis/ClipSnores.swift` | Find single snores in a clip |
| Shared `SleepStore/StoredMeasurements.swift` | Clip measurements on the event record |
| Shared `SleepGuardContentKit/Patterns/` | Card, sheet, all text |
| `Packages/Services/Sources/Services/SnoreMeasurer.swift`, `SnoreMeasuring.swift` | Measures stored clips in batches |
| `Packages/Features/Sources/Statistics/Views/SnoringPatternsView.swift` | Loads the report, turns it on and off |
| `Packages/Features/Sources/Statistics/Views/StatisticsLoadedView.swift` | Card in the dashboard's slot |
| `Packages/Features/Sources/Settings/Views/SettingsView+Values.swift` | Switch |

## Routes

| Route | Type | Presented by |
|-------|------|--------------|
| `SheetDestination.snoringPatterns` | Sheet | The card on Statistics |

## State

| State | Where | Scope |
|-------|-------|-------|
| `FeatureFlag.snoringPatterns` | Remote Config, default **off** | Card and Settings row |
| `snoringPatternsEnabled` | `UserPreferences`, default off | The person's choice |
| `SnoringPatterns.includesRhythm` | Shared constant, `false` | Whether clips are measured at all |
| `clipMeasurementData`, `clipMeasurementVersion` | `NightEventRecord` | Per clip; kept when the clip is deleted |
| The report | Not stored | Made when the sheet opens |

## Edge cases

- Fewer than 5 nights with 4 recorded hours: "3 of 5 nights recorded", no report.
- No snoring detected: says only that the phone didn't pick any up. Never "low" or "normal".
- Time the microphone was paused counts neither as snoring nor as quiet.
- Clips are measured before the storage limits delete them. The limits skip while a night records.
- Turning it off deletes the measurements.
- A little snoring draws short bars: a full bar is at least 20% of the night.

## Turning rhythm on

1. Label real clips, recorded with consent, and run `sh scripts/check-snore-accuracy.sh <folder>` in the shared repo.
2. If it passes, set `SnoringPatterns.includesRhythm` to `true` and release. The last 30 days' clips are then measured.
3. Before that release, say in the intro that clips are analysed, and time the first run and its battery use on a phone.

## Tasks Completed

F28-T1 to F28-T9.
