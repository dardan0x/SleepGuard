---
date: 2026-12-09
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - one feature with Snoring Patterns, highlighted card, breathing on the night
---

### Completed
- Decisions with the owner: Snoring Patterns goes inside Sleep Apnea Signs (segmented sheet: Breathing | Snoring); card "Sleep Apnea Signs?"; no `.pen` step; a "What is sleep apnea?" page one tap away; a clear result block at the top of the report.
- F29-T6 (SleepGuardShared), first part: `Palette.highlight`, `highlightCard()`, `SleepApneaSignsCard`. Approved by the owner from rendered screenshots.
- F29-T4 (SleepGuardShared): `Night.breathing`, kept in the checkpoint and on `NightRecord`; `apneaSignsEnabled` preference; a Debug-only switch in shared Settings.
- F29-T4 (SleepGuard): recording measures breathing when the switch is on (Debug builds only), and the night keeps the result.
- F16-T1 (SleepGuardUIKitWay): the same in `RecordingSession`.

### Technical Details
- The finder gets every buffer's breathing level (not the 20 Hz samples), timed from the night's start. A melody or a call stops the buffers, and the finder starts over after a 1 s gap.
- The result goes on the night at each 2-minute checkpoint and at the stop, so a crash keeps what was heard up to the last checkpoint.
- Store change is additive (`breathingData: Data?`); old checkpoints without the key read as the check being off.
- Highlight colours: SleepGuard `#2F5FE8`; brands proposed in the F16 tracker.

### Files Changed
| File | Lines | What Changed |
|------|-------|--------------|
| `Packages/AudioEngine/Sources/Engine/AudioRecording.swift` | +6/-2 | `breathingDB`, `startRecording(rawAudioFileName:measuresBreathing:)` |
| `Packages/AudioEngine/Sources/Engine/AudioRecorder.swift` | +6/-2 | Passes the flag to the engine, keeps the latest level |
| `Packages/Config/Sources/UserPreferences*.swift` | +16 | `apneaSignsEnabled` |
| `Packages/Services/Sources/Services/Session/SessionRecordingController.swift` | +25 | Finder fed per buffer; result on the night at checkpoint and stop |
| `Packages/Services/TestSupport/FakeSystemServices.swift` | +7/-1 | Fake records `measuresBreathing` |
| `Packages/Services/Tests/BreathingRecordingTests.swift` | new | On: the night carries breathing; off: nothing measured |
| `Packages/Services/Tests/ServiceOverrideTests.swift` | 1 | New start signature |
| `Packages/Features/Sources/Settings/Views/SettingsView+Values.swift` | +3/-1 | Debug switch |
| `docs/adr/0012-*.md`, `docs/adr/0013-*.md` | notes | The merge |
| `docs/trackers/f29-apnea-signs.md`, `docs/FeatureTracker.md` | edited | T3/T4 done, decisions, T6 started |
| Shared design kit, content kit, strings | edited | Highlight, card, Settings row |
| Shared `SleepCore`, `SleepFiles`, `SleepStore`, `SleepSettings` | edited | Breathing on the night, preference |

### Architecture Decisions
- One feature with two segments rather than one long page: each part has its own switch and states, and Snoring Patterns' content stays unchanged (ADR 0013 note).
- The finder lives where each app assembles the night (controller / recording actor), not in the shared engine: the engine stays a capture, and the night's rules stay in SleepCore.

### Build Status
- SleepGuardShared: 314 macOS tests and the kit tests pass.
- SleepGuard against the local shared: app builds; Services tests (74) pass; layering, imports, view-size checks pass.
- SleepGuardUIKitWay against the local shared: in-app lane passes for all four brands; SleepDomainTests (90) pass. Settings snapshots updated for the new row.

### Suggested Branch
`feature/f29/t4-breathing-on-night`

### Suggested Commit
`F29-T4 — Measure breathing while recording (Debug)`
- Breathing level per buffer to `BreathingPauseFinder`; result on the night at checkpoint and stop
- `apneaSignsEnabled` preference with a Debug switch in Settings
- Tests for on and off

### Changes done
- Committed on task branches in all three repos; merged into the feature branches when the tests pass.

### Next Session
- The owner tags a shared release with T4 and T6 (so both apps build against it), then `scripts/bump-shared.sh`.
- F29-T5: Apple Health read and the combining rules.

### Open Questions
- Dawn's highlight: rust or a blue.
- Turn the Debug switch on for real nights now, to see how much breathing is heard.
