# ADR 0012: Snoring Patterns describes sounds; it doesn't assess sleep apnea

- **Status:** Accepted
- **Date:** 2026-12-07
- **Task:** F28-T1

## Context

The request was a "Sleep Apnea AI Probability" from the nights already recorded. Three things stand in the way.

**The audio we keep misses the part that matters.** A clip starts at a detected snore and ends about 10 s after the last one. Audio between events isn't kept. Published audio screening systems analyse the whole night ([Han 2024](https://jamanetwork.com/journals/jamaotolaryngology/fullarticle/2812069), [FDA K173974](https://www.accessdata.fda.gov/cdrh_docs/pdf17/K173974.pdf)).

**A stored burst isn't a snore.** The sound classifier answers every 1.5 s about a 3 s window (measured in the replay fixtures). `SnoreBurst` is a run of samples above its gate, so one burst can hold dozens of snores: the longest in the `loud-onset` fixture is 222 s, while its loudness peaks about every 3 s. Statistics on bursts would describe the classifier.

**A risk output is a medical device claim.** The FDA has a Class II type for "over-the-counter device to assess risk of sleep apnea" (21 CFR 868.2378, [DEN230041](https://www.accessdata.fda.gov/cdrh_docs/reviews/DEN230041.pdf)), which requires clinical testing. The EU counts prediction of disease as a medical purpose ([MDCG 2019-11](https://health.ec.europa.eu/document/download/b45335c5-1679-4c71-a91c-fc7a4d37f12b_en)). A disclaimer doesn't change what a feature is for. This is our reading, not legal advice.

## Decision

Build **Snoring Patterns**: an opt-in report over several nights, made by fixed rules on the device.

- **It says** how often and how much snoring was detected, how similar the nights are, the rhythm of the snores in the clips, and what changed.
- **It never shows** a probability, a score, a risk level, or the name of a disease. The note about seeing a doctor is the same for everyone and never depends on the result.
- **Data quality is separate from the findings.** Too little data gives "not enough data", not a weak result.
- **Snores come from the clip's loudness**, not from bursts. The stored spectral averages aren't used either: they include the clip's silent end.
- **These are not breathing pauses:** a gap between snores, the 10 s that closes an event, a melody gap, an interruption. Time the microphone was paused counts as not heard.
- **No machine learning, and no plug-in point for it.** A model would need other input (continuous audio), so an interface made now would be a guess.
- **Live detection doesn't change.** Measuring happens after a night is saved.

Both apps get the feature. SleepGuardShared holds everything that can be shared:

| SleepGuardShared | Each app |
|---|---|
| `SleepCore`: finding snores, choosing clips, the report | When measuring runs |
| `SleepAudioKit`: reading a clip | How it reaches its store |
| `SleepStore`: measurements on the event record | Navigation and the screen's state |
| `SleepSettings`: the opt-in | Availability: a remote flag here, a brand value in SleepGuardUIKitWay |
| `SleepGuardContentKit`, `SleepStrings`: card, sheet, text | |

**Note (2026-12-09, F29):** in Debug builds this report becomes the Snoring segment of Sleep Apnea Signs ([ADR 0013](0013-apnea-signs.md)). Its rules here don't change: the segment never shows a score, a risk level or a result-dependent doctor note, whatever the breathing segment beside it says.

## Consequences

**Better:**
- Every sentence in the report can be traced to a number we measured.
- Measurements are stored on the event, so they outlive the clip (30 days and 500 MB by default).
- Both apps give the same report for the same nights.

**Limits, honestly:**
- It doesn't answer "could I have sleep apnea?". Someone with it can get an unremarkable report, so the report must never read as reassurance.
- Nights with the Snore Interrupter on have little audio: the clip closes at the first melody.
- It can't tell who in the room is snoring.
- The thresholds (5 nights, 4 hours, 6 dB) are engineering choices, not clinical ones.
- The rhythm finding ships only if the segmenter passes its accuracy check on hand-labelled clips (F28-T3).

## Alternatives

- **A rule-based risk score:** nobody has validated the weights, so "72%" would only mean that our weights added up to 72.
- **An audio model:** we found none with a usable licence, published weights and validation on unseen patients. The public data has almost no healthy sleepers, so false alarms can't be measured.
- **Record the whole night:** much more private audio on the phone, with no evidence yet that it would help this report.
- **The regulated route:** possible later, with its own research, clinical study and decision.
