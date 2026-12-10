# F29 — Sleep Apnea Signs

> Auto-updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (behind the remote flag `apneaSigns`, off by default) |
| **Priority** | P1 |
| **Version** | Release builds behind the remote flag `apneaSigns`, off by default (T9) |
| **Blocked By** | — |
| **Started** | 2026-12-08 |
| **Completed** | 2026-12-09 |
| **Feature Doc** | [f29-apnea-signs.md](../features/f29-apnea-signs.md) |

## Summary

A switch that makes each night listen for pauses in breathing as well as snoring, and a report that lists the signs found, together with Apple Watch data. It lists signs and never scores them ([ADR 0013](../adr/0013-apnea-signs.md)). The shared parts live in SleepGuardShared; SleepGuardUIKitWay's part is its F16.

**Branches:** `feature/f29-apnea-signs` in SleepGuard and SleepGuardShared. Task branches are merged into it locally. The owner merges it.

## Tasks

| ID | Task | Type | Status | Depends On | Repo | Started | Completed |
|----|------|------|--------|------------|------|---------|-----------|
| F29-T1 | ADR 0013, tracker | Docs | Done | — | SleepGuard | 2026-12-08 | 2026-12-08 |
| F29-T2 | Breathing level and pause finder | Logic | Done | T1 | Shared | 2026-12-08 | 2026-12-08 |
| F29-T3 | Test on sleep-lab nights and on a phone night | Research | Done (owner continued, 2026-12-09) | T2 | Shared | 2026-12-08 | 2026-12-09 |
| F29-T4 | `breathing` on the night, checkpoint, store, preference; measured while recording in Debug | Model | Done | T3 | Shared, SleepGuard | 2026-12-09 | 2026-12-09 |
| F29-T5 | Apple Health read and combining rules | Logic | Done | T4 | Shared | 2026-12-09 | 2026-12-09 |
| F29-T6 | UI in SwiftUI, no `.pen` (owner, 2026-12-09): card, segmented sheet, explainer, placement animation, report | Design | Done (owner approved screenshots) | T5 | Shared | 2026-12-09 | 2026-12-09 |
| F29-T7 | Strings, PDF, tests | UI | Done | T6, owner checks screenshots | Shared | 2026-12-09 | 2026-12-09 |
| F29-T8 | Health, screen, Statistics card, feature doc | UI | Done | T7, release tag | SleepGuard | 2026-12-09 | 2026-12-09 |
| F29-T9 | Remote flag `apneaSigns` (off by default) instead of Debug only; Snoring segment follows its own flag | Config | Done (Shared 0.42.0) | T8 | Shared, SleepGuard | 2026-12-10 | 2026-12-10 |

## Decisions (2026-12-09)

- **One feature.** Snoring Patterns goes inside Sleep Apnea Signs: one highlighted card on Statistics, a sheet with a segmented control, **Breathing** (default) | **Snoring**. Each segment keeps its own switch and states. Release builds keep the plain Snoring Patterns card and sheet.
- **Name.** Card: "Sleep Apnea Signs?" with "Let your phone listen for pauses in your breathing."; sheet: "Sleep Apnea Signs". Debug only.
- **Highlight.** `Palette.highlight`, SleepGuard `#2F5FE8`; `highlightCard()` in the design kit. SleepGuardUIKitWay brands set their own in F16: Nocturne `#5B4BFF`, Dawn a blue `#3B6FD4` (owner, 2026-12-09: not rust, which reads as a warning), Lite `#2B7FD9`.
- **Explain sleep apnea.** An ⓘ in the sheet header, a row at the top of the intro and a link under every result open a one-minute "What is sleep apnea?" page. The report starts with one clear block: signs found / no signs in these nights / couldn't hear well.
- **No `.pen` step.** The UI is built in SwiftUI in the content kit; the owner checks simulator screenshots.

## Breathing on the night (F29-T4)

- `Night.breathing` (`NightBreathing?`): in the checkpoint (optional key) and on `NightRecord.breathingData` (additive). `nil` means the check was off.
- `SleepPreferences.apneaSignsEnabled`, with a Debug-only switch in Settings ("Sleep Apnea Signs").
- SleepGuard: `SessionRecordingController` feeds every buffer's breathing level to `BreathingPauseFinder` and puts its result on the night at each 2-minute checkpoint and at the stop. SleepGuardUIKitWay: `RecordingSession` does the same on its draft (F16-T1).
- Turn the switch on in Debug to collect real nights now; the report comes in T5–T6.

## Share with a doctor (F29-T7)

`ApneaSignsPDF.render(_:appName:date:)` / `write(…to:)`: one US Letter page in the night report's printed look, file `<App>-Sleep-Apnea-Signs-<yyyy-MM-dd>.pdf`. It holds the result, each sign with its numbers and source, Apple's credit (or "No Apple Watch data found"), a bar per night with its number, what it couldn't hear, the doctor note, and a footer: made from sounds recorded by a phone, not a diagnosis, not counted the way a sleep test counts. No AHI anywhere. `LocalizableCatalogTests.apneaSignsListsSignsAndNeverScores` fails on AHI, risk, percentage, likelihood, "normal", "healthy" or a score in any `apneaSigns` string, and checks that "no signs" says it can't rule sleep apnea out.

## The sheet (F29-T6)

`SleepApneaSignsContent` in the content kit (values and closures in, `ApneaSignsActions`): a header with ⓘ (What is sleep apnea?) and Close, a Breathing | Snoring pill picker (the app keeps the chosen segment), and Snoring Patterns without its header in the Snoring part. Breathing shows the intro (placement animation, Apple Watch switch), collecting (a tip when last night was too quiet), or the report: the result first, each sign with its source, a bar per night, snoring as context, limitations, When to see a doctor (on every result), How it works, Keep recording, Turn Off. Every screen renders in `ApneaSignsSheetGallery` in two themes. Wording differs from the copy draft in two places: no "4 hours" (a night needs 1 h heard), and the Apple rule reads "We show this sign when…".

## Combining rules (F29-T5)

SleepCore `ApneaSigns.make(from:apple:now:)` gives an `ApneaSignsReport`; SleepHealthKit `HealthKitBreathing` reads Apple's data (iOS 18, read only, its own permission request). Engineering choices, not clinical ones:

| Rule | Value |
|---|---|
| Window | last 30 days |
| Phone nights for a result | 5 recorded with the check on (current finder version only) |
| A night heard well | breathing heard 1 h or more while asleep; Watch time awake left out |
| Elevated phone night | 10 or more pauses per hour heard (the F29-T3 limit, still untested on other data) |
| Pause sign | half or more of at least 3 nights heard well are elevated |
| Apple sign | half or more of at least 10 Breathing Disturbances nights elevated (Apple's own classification), or any Apple sleep apnea notification |
| Snoring | context only (`snoringNights`) |

Outcome, in order: **signs found** if any sign; **no signs** if the phone nights or Apple's 10 nights could decide; **not enough data** under 5 phone nights; otherwise **couldn't hear well**. Missing Apple data is `apple == nil`, shown as "No Apple Watch data found". No percentage, risk or AHI anywhere.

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

## Phone recordings of diagnosed patients (F29-T3)

[Tao et al. 2025](https://doi.org/10.57760/sciencedb.19070) (CC BY 4.0): 50 patients with sleep apnea, an OPPO Reno8 on the bedside table, events scored by doctors from simultaneous polysomnography. Four patients were evaluated, chosen by number of apneas, with finder version 1 unchanged. Recordings stay outside the repo. The audio is 8 kHz, so the level is everything above 1 kHz (the app's band is 1–4 kHz at 48 kHz). The phone recordings cover only part of each night. Patient 02's events fit the audio best 560 s earlier (found from the loudness around events, not from the finder).

| Patient | Events/h asleep (apneas) | Breathing heard | Pauses | Right (by chance) | Pauses/h heard | Apneas caught | Median minute over the room |
|---|---|---|---|---|---|---|---|
| 02 | 56 (37) | 63% | 205 | 82% (49%) | 55 | 121 of 218 | 9.0 dB |
| 24 | 37 (35) | 43% | 133 | 82% (52%) | 50 | 105 of 201 | 8.4 dB |
| 36 | 19 (17) | 37% | 172 | 24% (12%) | 43 | 38 of 126 | 10.9 dB |
| 01 | 12 (0, hypopneas) | 12% | 13 | 15% (8%) | 18 | 0 of 1 | 3.0 dB |

**What it means:** a phone on a bedside table heard these patients' breathing about as well as the lab microphone did (8–11 dB; the lab 8.2 dB, the owner's night 1.7 dB). In the two most severe patients, pauses were as accurate as in the lab. Patient 36 got many pauses that weren't events, all night long, which would read as more severe than it is. Patient 01 (hypopneas only) got few pauses, most of them wrong. Four patients are too few for a result; they show the method can work on a phone, and that its false alarms are unexplained.

## The whole report on 48 diagnosed patients (2026-12-09)

Every Tao phone recording through the app's own finder and `ApneaSigns.make`, one night treated as five ([session](../sessions/2026-12-09-f29-tao-whole-report-and-research.md)).

| Lab result | Patients | Signs found | No signs found | Too quiet to hear |
|---|---|---|---|---|
| Severe (AHI 30+) | 23 | 19 | 1 | 3 |
| Moderate (15–30) | 15 | 10 | 1 | 4 |
| Mild (5–15) | 9 | 1 | 2 | 6 |
| Under 5 | 1 | 0 | 0 | 1 |

Heard well, moderate to severe: 29 of 31. Mild apnea (hypopneas) mostly missed; a third of nights too quiet; false alarms unknown (no healthy sleepers in any public phone dataset).

## The whole report on APSAA's 32 scored nights (2026-12-10)

Home polygraphy with synchronized 4 kHz audio ([session](../sessions/2026-12-10-f29-apsaa-check.md)). Severe: 17 of 18 signs found; moderate: 8 of 12 (the 4 misses at 5.8–7.4 pauses/h); both low nights (AHI 4.3, 5.1) no sign. Every night heard; pauses 81% right (chance 30%); rank correlation with the scored rate 0.79.

## Pause cap and limit (2026-12-10)

Capping pauses at 60 s is supported (real apneas over 60 s: 0.7–1.5%; our pauses over 60 s: 0–28% right; the owner's nights fall from 7.3 and 5.2 to 2.4 and 4.3 per hour). Lowering the limit to 6 is not: 6 ≈ AHI 9, 10 ≈ AHI 15 (the level cleared screeners target); +3 of 61 caught, not significant ([session](../sessions/2026-12-10-f29-cap-and-limit-research.md)).

## Waiting on the owner

- **To judge the 5 pauses:** listen to the clips and say whether breathing stopped.
- **The decision after T3:** continue with the pause sign, or with Apple Watch data only.

## Notes

- F29-T8: checked on the simulator: the card on Statistics opens the sheet, Turn On shows "0 of 5 nights recorded". Apple Watch data needs a supported Watch on a device. Sleep stages for the report need the existing sleep read permission.
- F29-T5: the owner's phone night (5.3 pauses per hour heard, 57 min heard) would not count as elevated, and alone it is one night: no sign.
- F29-T3: the first phone night was lost: the default 500 MB limit most likely deleted the raw recording when the night was saved. Debug builds now skip the storage limits while raw recording is on, and show the share button on nights with clips. Xcode's tools can't read the app group folder.
- F29-T3: gasps dropped as a supporting sign. Apple's classifier rarely hears them (ADR 0013).
- F29-T2: `BreathingPauseFinder`, `BreathingLevelMeter`, `NightBreathing` in SleepCore; `CaptureEngine.start(measuresBreathing:)`. Nothing in the apps uses it yet, and detection output is unchanged.
- F29-T1: approval covers T1–T3. The rest starts after the owner has seen T3's results.
