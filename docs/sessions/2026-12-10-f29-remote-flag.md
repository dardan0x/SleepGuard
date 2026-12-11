---
date: 2026-12-10
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - a remote flag instead of Debug only, and a plan for Pro
---

### Completed
- Planned (owner approved): turning Sleep Apnea Signs on from Firebase Remote Config in SleepGuard only; Pro later with StoreKit 2, paywall at Turn On, no grandfathering (past free users need Pro too; their last report stays readable).
- F29-T9: `FeatureFlag.apneaSigns`, off by default, replaces every `#if DEBUG` gate: the Statistics card, the sheet route, the Settings switch, and measuring while recording.
- Shared: the sheet hides its Snoring segment when the app passes no Snoring Patterns state.

- Moved to Shared (0.43.0): `ApneaSigns.report` loads the report the same way in both apps (Health asked only for nights that count); SleepGuard's sheet tab and Apple Watch choice are stored by the shared `SleepPreferences` (`apneaSignsShowsSnoring`, `apneaSignsUsesAppleWatch`) like UIKitWay's, not under its own keys (nothing shipped, so no migration).

### Technical Details
- `SessionRecordingController` reads `appConfig.isEnabled(.apneaSigns) && preferences.apneaSignsEnabled` once at start; remote values are also held for the night (`holdRemoteUpdates`).
- With the flag off the card is the plain Snoring Patterns card (if its flag is on) and opens `.snoringPatterns`.
- `SleepApneaSignsContent(snoring: SnoringPatternsState?)`: `nil` = Breathing only, no picker. SleepGuard passes `nil` when `snoringPatterns` is off, after the 0.42.0 bump.
- To turn it on: `"apneaSigns": true` in the `feature_flags` JSON; in Debug, Debug Config.

### Files Changed
- Shared: `SleepApneaSignsContent.swift`, `ApneaSignsSheetGallery.swift`, `ApneaSignsContentTests.swift`
- `Packages/Models/Sources/Data/AppConfigModels.swift`: the flag
- `Packages/Features/Sources/Statistics/Views/StatisticsLoadedView.swift`, `StatisticsDashboardView.swift`, `ApneaSignsView.swift` (comment): card and route
- `Packages/Features/Sources/Settings/Views/SettingsView+Values.swift`: the switch
- `Packages/Services/Sources/Services/Session/SessionRecordingController.swift`: measuring
- `Packages/Services/Tests/BreathingRecordingTests.swift`: default off, both needed, mid-night change
- `docs/adr/0013-apnea-signs.md`, `docs/features/f29-apnea-signs.md`, `docs/trackers/f29-apnea-signs.md`, `docs/FeatureTracker.md`, `docs/TECHNICAL_OVERVIEW.md`

### Architecture Decisions
- ADR 0013 amended: a remote flag, off by default, instead of Debug only. Gives up the guarantee that a remote change can't publish a medical claim; regulatory advice, App Review (1.4.1, 2.3.1) and the App Privacy label come before turning it on.
- UIKitWay stays Debug only (no remote config there).

### Build Status
- Shared content kit tests: 42 passed. SleepGuard Models 73, Services 76, Features 12 passed. Layering, imports and view-size checks pass. App builds and runs; with the flag off, no card and no Settings switch.

### Suggested Branch
`feature/f29/t9-remote-flag`

### Suggested Commit
`F29-T9 — Sleep Apnea Signs behind a remote flag`
- `FeatureFlag.apneaSigns`, off by default, replaces the Debug-only gates
- Tests: default off, flag and switch both needed, mid-night change waits

### Changes done
- Remote flag in place; Debug builds show the feature only with the flag on in Debug Config.

- Owner tagged Shared 0.42.0 (60 s cap and optional Snoring segment); both apps bumped; SleepGuard passes `snoring: nil` when `snoringPatterns` is off.
- Simulator (Debug overrides): flag on shows the card, the sheet and the Settings switch; with `snoringPatterns` off the sheet has no picker.

### Next Session
- Owner merges `feature/f29-apnea-signs` (SleepGuard, Shared) and `feature/f16-apnea-signs` (UIKitWay).

### Open Questions
- Before turning the flag on: regulatory advice, App Review notes, App Privacy label.
- Pro: subscription or one-time purchase; the in-app notice before Pro starts.
