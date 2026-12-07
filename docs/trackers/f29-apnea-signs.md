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
| F29-T2 | Breathing level and pause finder | Logic | Backlog | T1 | Shared | — | — |
| F29-T3 | Test on sleep-lab nights and on a phone night | Research | Backlog | T2 | Shared | — | — |
| F29-T4 | `breathing` on the night, checkpoint, store, preference | Model | Waiting for the owner's decision on T3 | T3 | Shared | — | — |
| F29-T5 | Apple Health read and combining rules | Logic | Backlog | T4 | Shared | — | — |
| F29-T6 | `.pen` design | Design | Backlog | T5 | SleepGuard | — | — |
| F29-T7 | Strings, card, report, PDF | UI | Backlog | T6, design review | Shared | — | — |
| F29-T8 | Recording, Health, screen, Settings, feature doc | UI | Backlog | T7, release tag | SleepGuard | — | — |

## Waiting on the owner

- **For T3:** one night from an iPhone with the Debug raw recording on (5 GB or more free).

## Notes

- F29-T1: approval covers T1–T3. The rest starts after the owner has seen T3's results.
