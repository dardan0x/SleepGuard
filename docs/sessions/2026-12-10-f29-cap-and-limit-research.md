---
date: 2026-12-10
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - should pauses be capped at 60 s and the limit lowered to 6?
---

### Completed
- Ran the owner's second night (6.6 h, 48 kHz) through the app's meter, finder and report as 5 nights: too quiet (58 min heard), 7 pauses, 7.3/h heard, 5 of them 72–117 s.
- Tested "pauses at most 60 s, limit 6 per hour heard" against three datasets, the owner's two nights and the literature. Re-ran the real finder with `pause = 10...60` on 82 nights (48 Tao, 32 APSAA, 2 owner).

### Technical Details
**The 60 s cap: supported.**
- Scored events longer than 60 s: apneas 0.7% (PSG-Audio, 34,798), 0.8% (APSAA, 5,303), 1.5% (Tao, 4,539); hypopneas 0.1–3.7%. Median apnea 18–24 s; literature median about 25 s ([PMC7987592](https://pmc.ncbi.nlm.nih.gov/articles/PMC7987592/)).
- Our pauses by length (APSAA): 10–45 s 81–84% right, 45–60 s 69%, 60–90 s 28%, 90–120 s 0%.
- Real finder with the cap: pauses right 78.1% → 78.9% (chance 31%); 2% of pauses removed; patients with AHI 15+: median rate unchanged, largest drop 20%; none changed outcome at limit 10.
- Owner's nights: 5.2 → 4.3 and 7.3 → 2.4 per hour heard.

**The limit of 6: not supported.**

| Limit (cap 60 s) | AHI 15+ caught (61 heard nights) | AHI under 15 flagged (5) |
|---|---|---|
| 5 | 59 | 1 |
| 6 | 57 | 1 |
| 7 | 56 | 1 |
| 8 | 54 | 1 |
| 10 | 54 | 1 |
| 12 | 50 | 1 |

- Pauses per hour heard ≈ 0.68 × AHI (Tao 0.77, APSAA 0.60): limit 10 ≈ AHI 15, limit 6 ≈ AHI 9.
- AHI 15 is what cleared screeners target: Samsung's watch (De Novo, eAHI 15: sensitivity 82.7%, specificity 87.7%), Apple's notification (moderate to severe).
- In the general population AHI 15+ is already 23% of women and 50% of men (HypnoLaus, median age 57, [PubMed 25682233](https://pubmed.ncbi.nlm.nih.gov/25682233/)); mild (5–15) more still. The USPSTF finds insufficient evidence for screening people without symptoms ([USPSTF 2022](https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/obstructive-sleep-apnea-in-adults-screening)). A limit near AHI 9 would flag a large share of ordinary adults.
- Lowering 10 → 6 gains 3 of 61 (4.9 points, bootstrap 95% CI 0 to 11.5): not shown, and found on the dataset that suggested it.
- Margin for people without apnea: the owner's nights (4.3, 2.4) and the lowest APSAA night (AHI 5.1: 4.3) sit 1.7 under 6 and 5.7 under 10. Healthy people have some real pauses (central apneas falling asleep, after sighs).
- The one flagged lower night (Tao 16, AHI 12.3, 15.4/h) has mild apnea, and is flagged at every limit.

### Recommendation
- Cap pauses at 60 s (`BreathingPauseFinder.Settings.pause = 10...60`, finder version 2). Keep the limit at 10.
- Accept the misses: moderate nights at 5–7 per hour. The report already says it can't rule out sleep apnea and lists when to see a doctor.
- Revisit the limit only with nights from people without apnea.

### Files Changed
| File | What Changed |
|------|--------------|
| `docs/sessions/2026-12-10-f29-cap-and-limit-research.md` | This note |
| `docs/trackers/f29-apnea-signs.md` | The decision input |

### Architecture Decisions
- None yet (owner decides).

### Build Status
- Docs only.

### Suggested Branch
`feature/f29/limit-research`

### Suggested Commit
`F29 — Research: 60 s pause cap and the pause limit`

### Changes done
- Merged into `feature/f29-apnea-signs` and pushed.

### Next Session
- If approved: the 60 s cap in Shared (finder version 2, tests), a release, both apps.

### Open Questions
- Cap at 60 s and keep 10 (recommended)?
