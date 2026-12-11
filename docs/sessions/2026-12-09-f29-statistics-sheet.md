---
date: 2026-12-09
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - the sheet in SleepGuard, F29 done (Debug)
---

### Completed
- The owner tagged SleepGuardShared 0.40.0; both apps bumped.
- F29-T8: in Debug, the Sleep Apnea Signs card on Statistics opens the sheet; Apple Health breathing read; doctor PDF through the share sheet; feature doc. F29 is done, Debug only.

### Technical Details
- `ApneaSignsView` (Statistics) loads nights with `breathingData`, and with Apple Watch data on: Apple's data for the window and sleep stages for nights without them (read, not stored). Snoring Patterns loads as in its own sheet (`SnoringPatternsView.reportState(in:)`, now shared by both).
- `HealthKitSyncing` gained `requestBreathingAuthorization()` and `breathingData(from:to:)` over the shared `HealthKitBreathing`; asked only when the person turns Apple Watch data on.
- Release builds keep the Snoring Patterns card and route; `#if DEBUG` in `StatisticsLoadedView` and `StatisticsDashboardView`.
- Checked on the simulator: card, sheet, intro with the animation and the switch, Turn On to "0 of 5 nights recorded".

### Files Changed
| File | What Changed |
|------|--------------|
| `Packages/*/Package.swift`, project, `Package.resolved` | SleepGuardShared 0.40.0 |
| `Packages/Config/Sources/UserPreferences*.swift` | `apneaSignsSegment`, `apneaSignsUsesAppleWatch` |
| `Packages/Health/Sources/HealthKitSync*.swift`, `TestSupport/FakeHealthKitSync.swift` | Breathing read |
| `Packages/Routing/Sources/Router.swift` | `SheetDestination.apneaSigns` |
| `Packages/Features/Package.swift` | Statistics depends on Health, SleepLogging |
| `Packages/Features/Sources/Statistics/Views/ApneaSignsView.swift` | new: the sheet's screen |
| `Packages/Features/Sources/Statistics/Views/SnoringPatternsView.swift` | `reportState(in:)` |
| `Packages/Features/Sources/Statistics/Views/StatisticsLoadedView.swift`, `StatisticsDashboardView.swift` | Card and route in Debug |
| `SleepGuard/Tabs/StatisticsTab.swift`, `SettingsTab.swift` | Present the sheet |
| `SleepGuard.xcodeproj/project.pbxproj` | Health read permission text |
| `docs/features/f29-apnea-signs.md`, `docs/TECHNICAL_OVERVIEW.md`, trackers | Feature doc, overview, F29 done |

### Architecture Decisions
- None new; ADR 0013 covers it.

### Build Status
- App builds; all package tests pass; layering, imports and view-size checks pass.

### Suggested Branch
`feature/f29/t8-apnea-signs-screen`

### Suggested Commit
`F29-T8 — Sleep Apnea Signs sheet in Statistics (Debug)`

### Changes done
- Merged into `feature/f29-apnea-signs` and pushed.

### Next Session
- F16-T2 and T3: the same sheet in SleepGuardUIKitWay, brand highlights.
- On a phone: nights with the switch on, battery, and Apple's data from a supported Watch.

### Open Questions
- The 10 pauses per hour limit needs other data before any release.
- Release needs regulatory advice (ADR 0013).
