# F30 — Pause clips in Sleep Apnea Signs

> Auto-updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | In progress |
| **Priority** | P1 |
| **Version** | Behind the `apneaSigns` remote flag, like F29 |
| **Blocked By** | — |
| **Started** | 2026-12-11 |
| **Completed** | — |
| **Feature Doc** | — |

> **Build note:** T4 uses shared APIs from `feature/f30-pause-clips` (after 0.44.0). Until that is tagged and the manifests bumped, this branch builds only against the local shared checkout.

## Summary

The Sleep Apnea Signs sheet lets you listen to a few of the breathing pauses it counted: breathing, the quiet, and the return. Clips are kept only from nights that reached the sign level (10 pauses per hour heard, heard well) and are deleted when the report says "no signs", when they leave the 30-day window, or when the check is turned off. Snore detection, snoring clips and the Snore Interrupter don't change ([ADR 0013](../adr/0013-apnea-signs.md)). SleepGuardUIKitWay's part is its F17.

**Branches:** `feature/f30-pause-clips` in SleepGuard and SleepGuardShared, from `feature/f29-apnea-signs` (F29 isn't on `main` yet). Task branches are merged into it locally. The owner merges it.

## Tasks

| ID | Task | Type | Status | Depends On | Repo | Started | Completed |
|----|------|------|--------|------------|------|---------|-----------|
| F30-T1 | ADR 0013 amendment, tracker | Docs | Done | — | SleepGuard | 2026-12-11 | 2026-12-11 |
| F30-T2 | `PauseClip`, `PauseClips` rules + tests | Logic | Done | T1 | Shared | 2026-12-11 | 2026-12-11 |
| F30-T3 | Pause audio ring, `savePauseClip`, storage sweep; ring tests | Audio | Done (needs tag) | T2 | Shared (tag) | 2026-12-11 | 2026-12-11 |
| F30-T4 | Recording, keep/delete, cleanup, storage limit, prune; parity test | Service | Done | T3 | SleepGuard | 2026-12-11 | 2026-12-11 |
| F30-T5 | "Listen to pauses" UI, intro wording, strings, screenshots | Design | Backlog | T3, owner checks screenshots | Shared (tag) | — | — |
| F30-T6 | Sheet and player, feature doc | UI | Backlog | T4, T5 | SleepGuard | — | — |

## Acceptance criteria (whole feature)

- [ ] Replay goldens unchanged; the same input with the check off and on gives the same snoring events and snoring clips.
- [ ] Snore Interrupter, snoring clip and storage limit tests pass unchanged; no clip contains a melody or spans a microphone break.
- [ ] With the check off, nothing new is allocated or written.
- [ ] Clips kept only from nights at the sign level, at most 5 per night; deleted on "no signs", after 30 days, when the check is turned off, and first under the storage limit.
- [ ] The sheet plays one clip at a time; deleting a night deletes its pause clips.

## Notes

- **T2–T3 (Shared):** no pending folder after all. Pause clips are named `pause-<id>.m4a` in the clips folder, and the night in progress lists them in `NightBreathing.clips` (so the checkpoint carries them). The storage sweep counts them as the night's files but not against the size limit, so they never push out snoring audio. The audio ring is made at every engine start, so a melody, a call or a route change empties it.
- **T4:** `PauseClipRecorder` saves each confirmed pause once the breathing after it is recorded (at most 10 a night). `SessionCommitter` keeps the 5 longest only on a night at the sign level, for recovered nights too. `PauseClipCleanup` runs at launch: everything while the check is off, everything on "no signs", and nights outside the window. Deleting or discarding a night deletes its pause clips. `measuringBreathingLeavesSnoringUnchanged` runs the same tapped night with the check off and on and expects the same events, clips and melody calls, and a pause clip only when measuring.
