---
date: 2026-12-11
feature: F30
branch: feature/f30-pause-clips
title: Pause clips in Sleep Apnea Signs (record, keep, listen)
---

### Completed
- F30-T1 to T6: the Sleep Apnea Signs sheet lists a few recordings of breathing pauses and plays them. Clips are kept only from nights at the sign level, at most 5 a night, and deleted on no signs, after 30 days or when the check is turned off.
- Shared 0.44.0 (sample nights with breathing) and 0.45.0 (pause clips) bumped in SleepGuard and, for 0.44.0, SleepGuardUIKitWay.

### Technical Details
- Shared: `PauseClips` rules; `PauseAudioRing` (90 s, about 16 kHz, made at every engine start) and `CaptureEngine.savePauseClip`; `NightFiles.pauseClipFileNames` (referenced, not counted against the size limit); the "Listen to pauses" card.
- App: `PauseClipRecorder` (in the recording controller), the keep or delete decision in `SessionCommitter`, `PauseClipCleanup` at launch and on Turn Off, `PauseClipPlayer` in Statistics, the list capped at 6.
- Snoring parity: `measuringBreathingLeavesSnoringUnchanged` runs the same tapped night with the check off and on and expects the same events, clips and melody calls, and a pause clip only when measuring.

### Files Changed
See [docs/features/f30-pause-clips.md](../features/f30-pause-clips.md).

### Architecture Decisions
- ADR 0013 amended ("Pause clips"): a few clips are kept; the intro says so.
- No pending folder: `pause-<id>.m4a` in the clips folder, listed on the night and the checkpoint.
- Pause clips are never counted against the size limit, rather than deleted first.

### Build Status
All SleepGuard package tests pass on 0.45.0 (Services 86, Features 15); the app builds; layering, imports and view size checks pass. Shared tests pass. Checked on the simulator with Debug sample clips.

### Suggested Branch
`feature/f30-pause-clips`

### Suggested Commit
`F30-T6 — Listen to pauses in the Sleep Apnea Signs sheet`

### Changes done
Committed and pushed to `feature/f30-pause-clips` in SleepGuard and SleepGuardShared.

### Next Session
- F17 in SleepGuardUIKitWay: the same (port, recording, keep or delete, cleanup, sheet).
- A real night on a phone with the check on and off: battery, memory, how the clips sound.

### Open Questions
- Breathing clips play through the snoring enhancement (80 Hz–1.5 kHz band and boost). The boost helps quiet breathing; the band may dull it. Decide after hearing real clips.
