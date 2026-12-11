# Feature: F30 — Pause clips in Sleep Apnea Signs

## Status: Done. Part of Sleep Apnea Signs, behind the remote flag `apneaSigns`
## Completed: 2026-12-11

## Summary

The Sleep Apnea Signs sheet lets you listen to a few of the breathing pauses it counted: a little breathing, the quiet, and the breathing that came back. Clips are kept only from nights that reached the sign level (10 pauses per hour heard, heard for an hour), 5 per night at most, and are deleted when the report finds no signs, after 30 days, or when the check is turned off. Snore detection, snoring clips and the Snore Interrupter are unchanged ([ADR 0013](../adr/0013-apnea-signs.md), "Pause clips"). Shared 0.45.0. SleepGuardUIKitWay's part is its F17.

## Files

| File | Purpose |
|------|---------|
| Shared `SleepCore/Breathing/NightBreathing.swift` | `PauseClip`, `NightBreathing.clips` (optional: older nights decode as `nil`) |
| Shared `SleepCore/Breathing/PauseClips.swift` | The rules: clip span (8 s before, 5 s after), 10 pending a night, keep the 5 longest at the sign level, expiry, file names |
| Shared `SleepCore/Storage/NightFiles.swift` | Pause clips belong to their night (not leftovers) but don't count against the size limit |
| Shared `SleepAudioKit/Capture/PauseAudioRing.swift`, `CaptureProcessor`, `CaptureEngine.savePauseClip` | The last 90 s of audio while breathing is measured, emptied at every engine start; saves `pause-<id>.m4a` |
| Shared `SleepGuardContentKit/ApneaSigns/ApneaSignsPauseClips.swift` | "Listen to pauses" card under a report; intro privacy line |
| `Packages/AudioEngine/Sources/Engine/AudioRecording.swift`, `AudioRecorder.swift` | `savePauseClip` |
| `Packages/Services/Sources/Services/Session/PauseClipRecorder.swift` | Saves each confirmed pause once the breathing after it is recorded |
| `Packages/Services/Sources/Services/Session/SessionRecordingController.swift` | Feeds it while breathing is measured; the night and checkpoint carry the clips; discard deletes them |
| `Packages/Services/Sources/Services/Session/SessionCommitter.swift` | Keeps or deletes a night's clips when it is saved (recovered nights too) |
| `Packages/Services/Sources/Services/PauseClipCleaning.swift`, `PauseClipCleanup.swift` | At launch: all while the check is off, all on no signs, nights outside the window; `removeAll` when turned off |
| `Packages/Services/Sources/Services/SessionFileCleanup.swift`, `StorageLimitEnforcer.swift` | A night's files include its pause clips |
| `Packages/Services/Sources/Services/MockDataGenerator.swift` | Debug: sample pause clips on the 3 newest nights at the sign level |
| `Packages/Features/Sources/Statistics/State/PauseClipPlayer.swift` | Plays one clip at a time (`ClipPlayerEngine`) |
| `Packages/Features/Sources/Statistics/Views/ApneaSignsView.swift` | Lists the 6 newest clips, plays them, deletes them on Turn Off |
| `Packages/Features/Sources/Settings/Views/SettingsView+Values.swift` | Turning the switch off deletes the clips |
| `SleepGuard/App/SleepGuardApp.swift` | `PauseClipCleanup.prune` in launch maintenance |

## Routes

None. The card is part of the Sleep Apnea Signs sheet.

## State

| State | Where | Scope |
|-------|-------|-------|
| A night's kept clips | `NightRecord.breathing.clips` (JSON in `breathingData`) | Stored, per night |
| Pending clips of the night recording | `PauseClipRecorder.pending`, the checkpoint | One night |
| Clip playing | `PauseClipPlayer.playing` | The sheet |

## Edge cases

- **A melody, a call or a route change during a pause:** the engine restarts and the ring is emptied, so the clip isn't saved; a clip never holds a melody or spans a break.
- **Crash:** the checkpoint lists the clips saved up to it; the recovered night is decided by `SessionCommitter` like any other. Files no night names are removed by the storage sweep.
- **Turned off mid-week:** clips go at once (sheet or Settings); while the flag is off they go at the next launch.
- **Storage limits:** pause clips go with their night's audio but never push out snoring clips.
- **Snoring parity:** `measuringBreathingLeavesSnoringUnchanged` runs the same tapped night with the check off and on.

## Not verified yet

A real night on a phone: battery and memory with the ring, and how the clips sound.

## Tasks Completed

F30-T1 to F30-T6.
