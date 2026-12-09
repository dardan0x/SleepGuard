---
date: 2026-12-09
feature: F29
branch: feature/f29-apnea-signs
title: Sleep apnea signs - the sheet and the doctor PDF
---

### Completed
- F29-T6 (SleepGuardShared): the Sleep Apnea Signs sheet, approved by the owner from rendered screenshots.
- F29-T7 (SleepGuardShared): the one-page Share with a doctor PDF; tests that the wording never scores.

### Technical Details
- `SleepApneaSignsContent(segment:breathing:snoring:usesAppleWatch:actions:)`: values and closures in; the app keeps the segment and the Apple Watch choice, and makes the PDF in `actions.share`.
- Snoring Patterns is embedded unchanged (`SnoringPatternsStack(showsHeader: false)`).
- The placement animation is a `Canvas` in a `TimelineView`, an 8 s loop; two stills with Reduce Motion.
- `ImageRenderer` draws the system Toggle as a placeholder in render tests; on a device it is a normal switch.
- A PDF bug found from the render (Apple data without a notification read as no Watch data) was fixed and is tested (`ApneaSignsText.pdfNotes`).

### Files Changed (SleepGuardShared)
| File | What Changed |
|------|--------------|
| `Sources/SleepGuardContentKit/ApneaSigns/*.swift` | new: content, breathing, intro, placement animation, waiting, report, sections, pages, text, PDF |
| `Sources/SleepGuardContentKit/ApneaSignsSheetGallery.swift` | new: every screen with sample values |
| `Sources/SleepGuardContentKit/Patterns/SnoringPatternsContent.swift` | `showsHeader` |
| `Sources/SleepCore/Breathing/ApneaSigns.swift` | rule constants public |
| `Sources/SleepStrings/*` | 114 strings |
| `Tests/SleepGuardContentKitTests/ApneaSignsContentTests.swift` | every screen in two themes; the PDF |
| `Tests/SleepStringsTests/LocalizableCatalogTests.swift` | wording rules |

### Files Changed (SleepGuard)
| File | What Changed |
|------|--------------|
| `docs/trackers/f29-apnea-signs.md` | T6, T7 done; sheet and PDF sections |
| `docs/FeatureTracker.md` | 7/8; activity; next T8 |

### Architecture Decisions
- The PDF uses printed colours, like the night report, not the app's theme.

### Build Status
- Shared: 334 macOS tests and 88 iOS tests pass.

### Suggested Branch
`feature/f29/t6-apnea-signs-sheet`, `feature/f29/t7-pdf-and-wording` (Shared)

### Suggested Commit
`F29-T7 — Share with a doctor PDF and wording tests`

### Changes done
- Merged into `feature/f29-apnea-signs` in Shared and pushed.

### Next Session
- Owner tags SleepGuardShared 0.40.0; then bump both apps, F29-T8 (SleepGuard screen, Health, Statistics card, feature doc), F16-T2 and T3 (UIKitWay).

### Open Questions
- The 10 pauses per hour limit still needs other data before any release.
