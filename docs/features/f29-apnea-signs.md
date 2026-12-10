# Feature: F29 — Sleep Apnea Signs

## Status: Done. Shown only when the remote flag `apneaSigns` is on (off by default; F29-T9)
## Completed: 2026-12-09

## Summary

A switch that makes each recorded night listen for pauses in breathing, and a report that lists the signs found in the last 30 days, together with Apple Watch data. It lists signs and never scores them: no percentage, risk level, AHI or "normal" ([ADR 0013](../adr/0013-apnea-signs.md)). Snoring Patterns ([F28](f28-snoring-patterns.md)) is the sheet's second part. Everything is computed on the phone. SleepGuardUIKitWay's part is its F16.

## Files

| File | Purpose |
|------|---------|
| Shared `SleepCore/Breathing/` | `BreathingLevelMeter`, `BreathingPauseFinder`, `NightBreathing`; `ApneaSigns` (the rules) and `ApneaSignsReport` |
| Shared `SleepAudioKit` `CaptureEngine.start(measuresBreathing:)` | Breathing level per buffer |
| Shared `SleepFiles/NightCheckpoint.swift`, `SleepStore/Records.swift`, `RecordMapping.swift` | Breathing on the night (checkpoint key, `breathingData`) |
| Shared `SleepHealthKit/HealthKitBreathing.swift` | Apple Watch Breathing Disturbances and Apple's notifications (iOS 18, read only) |
| Shared `SleepGuardDesignKit/Components/HighlightCard.swift`, `Palette.highlight` | The card's highlight |
| Shared `SleepGuardContentKit/ApneaSigns/` | Card, sheet, intro, placement animation, report, explainer, PDF, text |
| `Packages/Services/Sources/Services/Session/SessionRecordingController.swift` | Feeds the finder while recording (flag and switch on, read once at start) |
| `Packages/Health/Sources/HealthKitSync.swift`, `HealthKitSyncing.swift` | `requestBreathingAuthorization`, `breathingData(from:to:)` |
| `Packages/Config/Sources/UserPreferences.swift` | `apneaSignsEnabled`, `apneaSignsShowsSnoring`, `apneaSignsUsesAppleWatch`, all stored by the shared `PreferencesDefaults` |
| `Packages/Features/Sources/Statistics/Views/ApneaSignsView.swift` | Loads both parts, turns them on and off, shares the PDF |
| `Packages/Features/Sources/Statistics/Views/StatisticsLoadedView.swift` | The card (flag on) in the Snoring Patterns slot |
| `Packages/Features/Sources/Settings/Views/SettingsView+Values.swift` | The switch (flag on) |
| `Packages/Models/Sources/Data/AppConfigModels.swift` | `FeatureFlag.apneaSigns`, off by default (T9) |
| `Packages/Features/Sources/Statistics/Views/StatisticsDashboardView.swift` | The card opens the apnea sheet with the flag on, else Snoring Patterns |

## Routes

| Route | Type | Presented by |
|-------|------|--------------|
| `SheetDestination.apneaSigns` | Sheet | The card on Statistics (flag on) |

## State

| State | Where | Scope |
|-------|-------|-------|
| `apneaSignsEnabled` | `UserPreferences` (shared `SleepPreferences`), default off | Measuring while recording, with the flag on |
| `Night.breathing` | Checkpoint, `NightRecord.breathingData` | Per night; `nil` when the check was off |
| `apneaSignsShowsSnoring` | `UserPreferences` (shared `SleepPreferences`) | The sheet's last part |
| `apneaSignsUsesAppleWatch` | `UserPreferences` (shared `SleepPreferences`), default off | Read Apple's data and missing sleep stages |
| Apple Watch data, the report | Not stored | Read and made when the sheet opens |
| `FeatureFlag.apneaSigns` | Firebase `feature_flags` JSON, Debug Config override, default off | Card, sheet, Settings row, measuring; frozen for a recording night |

## Edge cases

- **Missing data is never "no signs":** fewer than 5 phone nights is "not enough nights"; enough nights heard too little is "too quiet to hear"; no Watch data is "No Apple Watch data found" (Health doesn't say whether reading was refused).
- **Silence alone is never a pause**, and a pause never spans a microphone break (melody, call).
- **Time awake** (Watch stages) is left out; nights without stored stages get them from Health when Apple Watch data is on. They are not stored.
- **Snoring is context only.** One night is never a sign.
- **A finder version change** leaves older nights out, so two versions never mix.
- **Flag off** (the default, and the remote kill switch): no card, sheet or Settings row, and nothing is measured. Stored nights keep their breathing, so turning it back on restores the report. A change during a night applies to the next night.
- **Snoring Patterns flag off:** the sheet has no Snoring segment, only Breathing.
- **Health permission:** breathing is asked separately, only when the person turns Apple Watch data on. Sleep stages need the existing sleep permission.

## Tasks Completed

F29-T1, F29-T2, F29-T3, F29-T4, F29-T5, F29-T6, F29-T7, F29-T8, F29-T9.
