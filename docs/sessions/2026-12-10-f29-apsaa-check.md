---
date: 2026-12-10
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - whole report on APSAA's 32 scored nights
---

### Completed
- Downloaded [APSAA](https://zenodo.org/records/14096541) (3.9 GB, md5 checked; owner's decision, 2026-12-10, on its academic/non-commercial terms) and ran all 32 nights through the app's finder and `ApneaSigns.make`, as for Tao. Each WAV was deleted after its levels were taken; the zip stays outside the repo.

### Technical Details
- **Data:** 32 full nights (Jaén, Spain, 2021–22), audio 4 kHz mono (sound up to 2 kHz, so the finder only gets 1–2 kHz of its 1–4 kHz band), home polygraphy (airflow, effort, SpO2) with manually scored events, already synchronized with the audio (airflow length = audio length). AHI here is events per recording hour (no sleep staging), so it reads a little low.
- **Results (one night treated as five):**

| Lab result | Nights | Signs found | No signs found | Too quiet |
|---|---|---|---|---|
| Severe (30+) | 18 | 17 | 1 | 0 |
| Moderate (15–30) | 12 | 8 | 4 | 0 |
| Mild (5–15) | 1 | 0 | 1 | 0 |
| Under 5 | 1 | 0 | 1 | 0 |

- Every night was heard well (1.5–6.4 h heard).
- Pauses right: 81% (chance 30%); 1,936 of 5,303 scored apneas caught.
- Pauses per hour follow the scored rate closely here: rank correlation 0.79 (Tao: 0.49).
- The 4 moderate nights with no signs had 5.8–7.4 pauses per hour, below the limit of 10, and their pauses were mostly right (57–92%): the finder hears real pauses but too few of them. One severe night (20211107C, AHI 43) got only 5 pauses in 3.4 h heard: not yet explained.
- The two lowest nights (AHI 4.3 and 5.1) gave 0.5 and 4.5 pauses per hour: no sign. With the owner's night (5.3), that is three low nights and no false alarm, too few to measure a rate.

### What it suggests
- A lower limit (about 6 pauses per hour) would have caught 3 of the 4 missed moderate nights and kept all three low nights below it. Not changed: tuning on three low nights would be guessing; it needs healthy nights first.
- Tao's "too quiet" nights were probably the phone recording, not the method: APSAA's recorder heard every night.

### Files Changed
| File | What Changed |
|------|--------------|
| `docs/sessions/2026-12-10-f29-apsaa-check.md` | This note |
| `docs/trackers/f29-apnea-signs.md` | The APSAA result |

### Architecture Decisions
- None.

### Build Status
- Docs only.

### Suggested Branch
`feature/f29/apsaa-check`

### Suggested Commit
`F29 — Whole-report check on APSAA's 32 scored nights`

### Changes done
- Merged into `feature/f29-apnea-signs` and pushed.

### Next Session
- Healthy nights with the check on (owner and others), then decide the limit (10 or about 6) and whether to try the shallow-breathing rule.

### Open Questions
- APSAA's page restricts use to academic, non-commercial work; the owner chose to use it for this check. Not for redistribution: no APSAA data goes into any repo.
