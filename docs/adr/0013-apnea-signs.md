# ADR 0013: Sleep apnea signs are listed, never scored, and stay off until a remote flag turns them on

- **Status:** Accepted
- **Date:** 2026-12-08
- **Task:** F29-T1; results and the gasp change added in F29-T3

## Context

The owner wants a switch that makes a night check for possible signs of sleep apnea as well as snoring, combining what a session has with Apple Watch data. [ADR 0012](0012-snoring-patterns-boundary.md) keeps Snoring Patterns away from that question, and that doesn't change: this is a separate feature with its own rules.

Three facts shape it:

- **Phone sound can carry the signal.** Products that listen all night report finding about 9 in 10 people with moderate or severe apnea ([Snorefox M](https://pmc.ncbi.nlm.nih.gov/articles/PMC13703860)). They have trained models tested against sleep studies. We have neither.
- **We keep the wrong audio.** Clips surround snoring. The quiet of a pause and the breath that ends it are mostly not recorded.
- **The claim is regulated.** The FDA has a Class II type for software that assesses the risk of sleep apnea (21 CFR 868.2378), and the EU counts prediction of disease as a medical purpose. A disclaimer doesn't change that. This is our reading, not legal advice.

## Decision

**Listen live and keep only the result.** While the check is on, a pause finder follows the level of breathing sounds during the night. The night keeps when breathing could be heard and when it paused (`NightBreathing`). No extra audio is stored, and there is no new file to clean up, recover or delete.

**List signs; never score them.**

| Source | Role |
|---|---|
| Pauses in breathing sound that repeat over several nights | Sign |
| Apple Watch Breathing Disturbances, by Apple's published rule, or Apple's notification | Sign, labelled as Apple's |
| Watch sleep stages | Leave out time awake |
| Snoring | Context. Never a sign alone |

**Gasps were dropped in F29-T3.** On the tuning patients, Apple's sound classifier gave a gasp a confidence of 0.3 or more after only 9% of marked apneas (2% elsewhere).

- **Never shown:** a percentage, a risk level, AHI, "normal", or good/bad colours.
- **"No signs found" always adds that it can't rule out sleep apnea.** The symptoms that need a doctor are shown whatever the result.
- **Silence alone is never a pause.** Breathing must be heard before it and return after it. A pause never spans a microphone break (melody, call).
- **Missing data is not a result.** Health doesn't say whether reading was refused, so no data reads as "no data found".
- **One place.** Nothing reaches the Sleep Score, night detail, briefing or notifications.

**Debug builds only** (replaced on 2026-12-10 by a remote flag, below). The feature isn't compiled into a Release build's screens, so a remote flag can't publish it. Releasing it is a separate decision of the owner, after regulatory advice.

**Proof before screens.** The finder is tested on sleep-lab nights with expert-marked events (F29-T3) before any UI is built. The bar, set before looking at results: on patients not used for tuning, at least 70% of found pauses overlap a marked event, and pauses per hour rise with the real severity (rank correlation of at least 0.6). If it misses, the pause sign stays off.

**Result: the bar is met, mostly on severe apnea.** 48 patients not used for tuning, 40 minutes each, evaluated once with the settings committed beforehand:

| | Result | Bar |
|---|---|---|
| Pauses at least half inside marked events | 90% of 387 (the same pauses moved to other times: 48%) | 70% |
| Rank correlation of pauses per hour heard with marked events per hour of sleep in the same 40 minutes | 0.75 | 0.6 |
| Marked events caught | 27% | none set |

Patients with 60 or more marked events an hour gave 311 of the 387 pauses. In the 14 patients under 15 an hour, all 8 pauses found were wrong. So single pauses mean nothing; only many of them, in a night that was heard well enough, can be a sign. The limits for that aren't set yet. The [tracker](../trackers/f29-apnea-signs.md) has the breakdown.

### One feature with Snoring Patterns (2026-12-09)

The owner merged the two: one highlighted "Sleep Apnea Signs?" card on Statistics opens a sheet with a **Breathing** and a **Snoring** segment. Snoring is the Snoring Patterns content, unchanged, and keeps ADR 0012's rules: no score, and a doctor note that never depends on its result. The breathing segment carries this ADR's rules. Release builds have no breathing segment, so they keep the plain Snoring Patterns card and sheet. A "What is sleep apnea?" page is one tap away on every screen, so someone who doesn't know how it is diagnosed reads that only a sleep test can tell.

### A remote flag instead of Debug only (F29-T9, 2026-12-10)

The owner wants to release it from Firebase Remote Config, so "Debug builds only" above is replaced: the feature is compiled into Release and shown only when the remote flag `apneaSigns` is on. The flag is **off by default**; Debug turns it on in Debug Config. It gates the Statistics card (otherwise the plain Snoring Patterns card), the sheet, the Settings switch and the listening while recording. Recording reads it once at the start, so a change during a night applies to the next one. Turning it off hides everything and stops measuring; stored nights keep their data. The Snoring segment shows only with Snoring Patterns' own flag on; without it, the sheet is Breathing only.

**What this gives up.** A remote change can now publish a medical claim to every user without a release, which is what Debug-only prevented. Before the flag goes on, the owner gets regulatory advice (the regulated claim above), checks App Review (guideline 1.4.1 for medical apps; 2.3.1, no hidden features switched on after review) and updates the App Privacy label for the Health read. UIKitWay has no remote config and stays Debug only (its ADR 0017).

### Pause clips (F30, 2026-12-11)

The owner wants people to hear the pauses behind a report, so "no extra audio" above is relaxed: a few **pause clips** (about 8 s of breathing, the quiet, the return; at most ~75 s) are kept, only from nights that reached the sign level (10 pauses per hour heard, heard for an hour while asleep), at most 5 per night. Clips of other nights are deleted when the night stops; kept clips are deleted when the report says "no signs", when they leave the 30-day window, and when the check is turned off; they go with their night under the storage limits but never count against the size limit, so they can't push out snoring clips. The sheet lists the 6 newest. They stay on the phone and never reach the PDF. The intro says so. A clip of someone not breathing is sensitive: same rules as snoring clips, deleted with the night.

**Snoring is untouched:** pause clips have their own buffer and writer; the snoring clip, detection, the replay goldens and the Snore Interrupter don't change, and a test feeds the same input with the check off and on and expects the same snoring events and clips.

### Ready to become Pro (F31, 2026-12-11)

The owner may make Sleep Apnea Signs a paid (Pro) feature later, from Remote Config, without a release. A second flag, `apneaSignsRequiresPro` (off by default), does it: with `apneaSigns` on, someone without Pro is **locked**. One rule, `ApneaSignsAccess` (hidden, available, locked), decides it for the card, the route, the Settings switch and recording; `ProAccessProviding` answers "has Pro" and is always false until StoreKit ships. No grandfathering: a free user who was using it is locked too.

Locked records nothing new and shows only part of what was made: the card stays; the sheet shows the intro, or the last report blurred (the result, numbers, Apple Watch, chart, notes and pause clips; untouchable and hidden from VoiceOver) with "When to see a doctor" readable; no Share, Turn On or Off, Apple Watch switch, or listening. The pause clips aren't deleted for being locked; they leave by the usual rules (30-day window, "no signs"). A version without StoreKit says "update the app to subscribe", with no price. The notice shows only while the flag is on, so App Review sees the app as today.

**What this gives up.** Charging for a feature that names a medical condition strengthens the case that it is a medical device; the regulatory advice above must cover the paid version before the flag goes on. People who used it free lose their report, which can read as taking something away; nothing is deleted for it. The result is blurred too (the owner's choice): someone whose report found signs no longer sees it unless they pay. "When to see a doctor" stays readable for everyone, and this is a point for the regulatory advice and App Review.

### Combining rules (F29-T5, 2026-12-09)

Fixed rules in SleepCore's `ApneaSigns`, with the values in the [tracker](../trackers/f29-apnea-signs.md). Pauses count only on nights heard for an hour while asleep, and they are a sign only when half or more of those nights reach 10 pauses per hour heard. Apple's data is a sign by Apple's own classification (half or more of at least 10 nights) or Apple's notification. The result is one of four: signs found, no signs, not enough data, couldn't hear well. "No signs" needs data that could decide. Apple's data is read when the report opens and never stored.

## Consequences

**Better:**
- Each sign can be traced to its numbers and its source.
- The result travels with the night: saved, recovered after a crash, deleted.
- Snoring detection doesn't change.

**Limits, honestly:**
- An improved finder can't be run again on old nights. The report covers 30 days, so it catches up within a month.
- Shallow breathing (hypopnea) is mostly missed, quiet breathers may not be heard, and a partner can hide or cause a pause.
- Finding nothing says little: 15 of the 48 patients were heard less than a quarter of the time, and 10 of those had 15 or more marked events an hour.
- The sleep-lab data has almost no healthy sleepers, so it can't measure false alarms. It also uses a lab microphone above the bed, not a phone on a nightstand.
- The thresholds are engineering choices, not clinical ones.

## Alternatives

- **A probability:** it would need people who also took a sleep test. Without them the number would be invented.
- **Keep a level track or the full audio:** lets old nights be analysed again, but adds a file type with storage, crash and deletion rules in both apps.
- **Use only Apple Watch data:** the validated part, but only for people with a recent Watch. It works without the pause sign, so it remains the fallback if the test fails.
- **A symptom questionnaire score:** the established one (STOP-Bang) needs permission, and our own would be unproven.
