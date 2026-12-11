---
date: 2026-12-09
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - whole report on 48 diagnosed patients, and what data could improve it
---

### Completed
- Ran every phone recording of the Tao et al. 2025 dataset (48 diagnosed patients, OPPO Reno8 on the bedside table, events scored from polysomnography) through the app's own code: `BreathingPauseFinder` fed one level per 50 ms, then `ApneaSigns.make`. The earlier T3 test checked single pauses on 4 patients; this asks what the report would say.
- Searched for more public data with sleep audio and scored events, to improve the finder and to measure false alarms.
- Deleted the downloaded Tao audio (1.6 GB plus each new file right after it was measured). Only the level files and annotations remain, outside the repo.

### Technical Details
- **Method:** each recording's 8 kHz audio → breathing level above 1 kHz per 50 ms (the app: 1–4 kHz at 48 kHz) → the pause finder (version 1, unchanged) → one `Night` with that `NightBreathing`, repeated on 5 dates (each patient has one night) → `ApneaSigns.make`, with no Apple data. Run again with the scored wake periods as Watch sleep stages. The audio wasn't aligned to the polysomnography clock except patient 02 (560 s); alignment doesn't affect the outcome, only which pauses were right.
- **Results by severity (lab AHI):**

| Lab result | Patients | Signs found | No signs found | Too quiet to hear |
|---|---|---|---|---|
| Severe (30+) | 23 | 19 | 1 | 3 |
| Moderate (15–30) | 15 | 10 | 1 | 4 |
| Mild (5–15) | 9 | 1 | 2 | 6 |
| Under 5 | 1 | 0 | 0 | 1 |

- Heard well (an hour or more): 34 of 48. Of those, moderate to severe: 29 of 31 got signs found; every patient with 15+ full apneas per hour did (15 of 15).
- "No signs found" in diagnosed patients: 03 (AHI 23, mostly hypopneas), 07 (6), 09 (32, heard 2.7 h, 6.7 pauses/h), 18 (10).
- 7 of 10 heard-well patients with under 5 full apneas per hour still got signs: hypopneas heard as pauses, or wrong pauses (as patient 36 in T3). Can't tell which.
- Pauses per hour follow the lab's AHI only loosely (rank correlation 0.49): the count is not a severity measure.
- Leaving out scored wake (the Apple Watch variant) changed one outcome of 48.
- **Reading:** where breathing is heard, the feature finds moderate to severe apnea; it misses most mild apnea (hypopneas: shallow breathing, not stopped); a third of nights are too quiet. The false-alarm rate is unknown: every patient has apnea.

### Research: data and methods
| Source | What it is | Use for us |
|---|---|---|
| [PSG-Audio](https://www.nature.com/articles/s41597-021-00977-w) (CC BY 4.0) | 212 lab nights, ambient mic about 1 m above the bed, scored events | Already used (T3). Only 3 of 191 patients have AHI under 5, so no false-alarm check |
| [Tao et al. 2025](https://www.nature.com/articles/s41597-025-05583-8) (CC BY 4.0) | 48 patients, smartphone on the bedside table | Used in full (above) |
| [APSAA](https://zenodo.org/records/14096541) (3.9 GB) | 32 full nights, audio + home polygraphy (airflow, effort bands, SpO2), Spain | New. CC BY 4.0, but the page adds academic, non-commercial use only and no redistribution: needs the owner's decision before use. Severity mix unknown |
| [Xu et al. 2025/26](https://arxiv.org/html/2509.14944) | 157 home nights, phone near the bed, 16 kHz, 16 nights AHI under 5 | Data not stated as public. Method: estimate breathing effort from the sound, then find events; AHI 5+ specificity only 0.62–0.69 |
| [medRxiv 2024](https://www.medrxiv.org/content/10.1101/2024.03.22.24304619v1) | Mic under the nose, loudness (RMS) based apnea and hypopnea detection | Supports a hypopnea rule: a sustained drop in breathing loudness, not only silence |
| [Smartphone meta-analysis](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9119483/) | Smartphone OSA screening studies | Smartphones screen moderate to severe OSA; mild is hard |

- No public dataset has phone audio from healthy sleepers with lab-scored nights. False alarms need our own nights from people without apnea (or APSAA, if its terms allow).

### Ideas to improve the finder (not built)
1. **Shallow-breathing events (hypopneas):** breathing heard, then its level drops by a set amount for 10 s or more without going silent, then recovers. Would catch more mild and moderate apnea, and raise false alarms: only worth trying with healthy nights to check against.
2. **Hear more nights:** a third were too quiet. Better placement guidance (already in the intro) or a level check on the first night ("we could hear your breathing for N minutes").
3. **Score nothing:** the 0.49 correlation confirms the report should keep listing signs without a number.

### Files Changed
| File | What Changed |
|------|--------------|
| `docs/sessions/2026-12-09-f29-tao-whole-report-and-research.md` | This note |
| `docs/trackers/f29-apnea-signs.md` | The 48-patient result |

### Architecture Decisions
- None.

### Build Status
- Docs only.

### Suggested Branch
`feature/f29/apnea-signs-research`

### Suggested Commit
`F29 — Whole-report check on 48 diagnosed patients, data research`

### Changes done
- Merged into `feature/f29-apnea-signs` and pushed.

### Next Session
- Owner: decide on APSAA's non-commercial terms; record nights without apnea (owner, others) with the check on, to measure false alarms.
- Then, if wanted: prototype the shallow-breathing rule and re-run both Tao and the healthy nights.

### Open Questions
- Is a product using APSAA for tuning within "academic and non-commercial use"? Likely not.
