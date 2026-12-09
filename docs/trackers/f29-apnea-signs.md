# F29 — Sleep Apnea Signs

> Auto-updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | In Progress |
| **Priority** | P1 |
| **Version** | Debug builds only until the owner decides to release it |
| **Blocked By** | — |
| **Started** | 2026-12-08 |
| **Completed** | — |
| **Feature Doc** | — |

## Summary

A switch that makes each night listen for pauses in breathing as well as snoring, and a report that lists the signs found, together with Apple Watch data. It lists signs and never scores them ([ADR 0013](../adr/0013-apnea-signs.md)). The shared parts live in SleepGuardShared; SleepGuardUIKitWay's part is its F16.

**Branches:** `feature/f29-apnea-signs` in SleepGuard and SleepGuardShared. Task branches are merged into it locally. The owner merges it.

## Tasks

| ID | Task | Type | Status | Depends On | Repo | Started | Completed |
|----|------|------|--------|------------|------|---------|-----------|
| F29-T1 | ADR 0013, tracker | Docs | Done | — | SleepGuard | 2026-12-08 | 2026-12-08 |
| F29-T2 | Breathing level and pause finder | Logic | Done | T1 | Shared | 2026-12-08 | 2026-12-08 |
| F29-T3 | Test on sleep-lab nights and on a phone night | Research | In Progress: sleep-lab test done, phone night waiting for the owner | T2 | Shared | 2026-12-08 | — |
| F29-T4 | `breathing` on the night, checkpoint, store, preference | Model | Waiting for the owner's decision on T3 | T3 | Shared | — | — |
| F29-T5 | Apple Health read and combining rules | Logic | Backlog | T4 | Shared | — | — |
| F29-T6 | `.pen` design | Design | Backlog | T5 | SleepGuard | — | — |
| F29-T7 | Strings, card, report, PDF | UI | Backlog | T6, design review | Shared | — | — |
| F29-T8 | Recording, Health, screen, Settings, feature doc | UI | Backlog | T7, release tag | SleepGuard | — | — |

## Sleep-lab result (F29-T3)

`sh scripts/check-breathing-pauses.sh <folder> check` in SleepGuardShared. Finder version 1, settings committed (3e0b4f1) before any of these patients was evaluated.

| Group | Patients | Pauses | Right | By chance | Events caught | Rank correlation |
|---|---|---|---|---|---|---|
| Tuning (optimistic) | 16 | 116 | 78% | 40% | 22% | 0.81 |
| **Check (counts)** | 48 | 387 | **90%** | 48% | 27% | **0.75** |

A pause is right when at least half of it lies in marked events. "By chance" is the same pauses moved to other times.

Check patients by marked events per hour of sleep, in the same 40 minutes (worked out after the result):

| Marked events/h | Patients | Heard at least 25% of the time | Pauses | Right |
|---|---|---|---|---|
| Under 15 | 14 | 9 | 8 | 0 |
| 15 to 29 | 4 | 1 | 7 | 3 |
| 30 to 59 | 15 | 9 | 61 | 49 |
| 60 or more | 15 | 14 | 311 | 298 |

**A possible limit, not yet tested.** Among the 33 patients heard at least 25% of the time, 10 or more pauses per hour heard was reached by 17 of 24 with 15 or more marked events an hour, and by 0 of 9 below that. The limit was picked after seeing these patients, so it needs other data before it counts.

**What this doesn't show:** whole nights, an iPhone on a nightstand (the lab microphone hung about 1 m above the bed), or false alarms in healthy people. The recordings come from the Hugging Face mirror, tagged CC BY 4.0; the licence on the dataset's own page couldn't be read.

## Phone night (F29-T3)

One night of the owner's, 6.0 h, an iPhone on the nightstand, raw recording analysed on the Mac only (not kept in the repo). Same level meter and finder (version 1) as the app.

| | Phone night | Sleep-lab patients |
|---|---|---|
| Breathing heard | 57 min, 16% of the night | — |
| Of the minutes heard, with snoring | 52 of 59 | — |
| Loudest 10% of the breathing band over the room, median minute | 1.7 dB (minutes without snoring: 1.3 dB) | 8.2 dB (median patient) |
| Minutes over the 7 dB a breath needs | 22% | — |
| Pauses found | 5 (5.3 per hour heard) | — |

**What it means:** this phone heard breathing almost only while its owner snored. Quiet breathing stayed close to the room's level, so a night without snoring gives the finder almost nothing, and "no signs" would mostly mean "not heard". Without a sleep test, nobody knows whether the 5 pauses were real.

**A hypothesis, untested:** a faint rhythm of about 16 a minute, a breathing rate, shows in 31% of the minutes without snoring. A detector that follows the rhythm, not single breaths, might hear more. It would have to be tuned and checked on the lab recordings like version 1.


- **To judge the 5 pauses:** listen to the clips and say whether breathing stopped.
- **The decision after T3:** continue with the pause sign, or with Apple Watch data only.

- **For T3:** one night from an iPhone with the Debug raw recording on (about 5.5 GB for 8 hours), shared from the night's detail screen. Share it before turning the setting off: the storage limits apply again then.

## Notes

- F29-T3: the first phone night was lost: the default 500 MB limit most likely deleted the raw recording when the night was saved. Debug builds now skip the storage limits while raw recording is on, and show the share button on nights with clips. Xcode's tools can't read the app group folder.
- F29-T3: gasps dropped as a supporting sign. Apple's classifier rarely hears them (ADR 0013).
- F29-T2: `BreathingPauseFinder`, `BreathingLevelMeter`, `NightBreathing` in SleepCore; `CaptureEngine.start(measuresBreathing:)`. Nothing in the apps uses it yet, and detection output is unchanged.
- F29-T1: approval covers T1–T3. The rest starts after the owner has seen T3's results.
