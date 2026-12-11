# F31 — Sleep Apnea Signs ready to become Pro

> Auto-updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (StoreKit release open) |
| **Priority** | P1 |
| **Version** | Behind `apneaSigns` and `apneaSignsRequiresPro` (both off by default) |
| **Blocked By** | — |
| **Started** | 2026-12-11 |
| **Completed** | 2026-12-11 |
| **Feature Doc** | [ADR 0013](../adr/0013-apnea-signs.md) (Ready to become Pro) |

## Summary

A remote flag, `apneaSignsRequiresPro`, can make Sleep Apnea Signs a Pro feature without a release. Without Pro, someone is locked: the card stays, the sheet shows the intro, or the last report blurred (result, details, clips) with the doctor advice readable, under a notice ("update the app to subscribe" until StoreKit ships), Settings has no switch, and nights aren't listened to. No grandfathering. StoreKit, the paywall and Restore come in a later release; only the inside of `ProAccess` and the notice's button change then.

**Branches:** `feature/f31-apnea-pro` in SleepGuard and SleepGuardShared, from `feature/f29-apnea-signs`. Task branches are merged into it locally. The owner tags Shared and merges.

## Tasks

| ID | Task | Type | Status | Depends On | Repo | Started | Completed |
|----|------|------|--------|------------|------|---------|-----------|
| F31-T1 | ADR 0013 amendment, tracker | Docs | Done | — | SleepGuard | 2026-12-11 | 2026-12-11 |
| F31-T2 | `ApneaSignsLock`, locked layout (report and clips blurred, doctor advice readable), strings, gallery, tests | UI | Done (owner checks screenshots, tags) | T1 | Shared | 2026-12-11 | 2026-12-11 |
| F31-T3 | Flag, `ProAccessProviding` + fake, `ApneaSignsAccess`, call sites, locked sheet, bump | Logic + UI | Done | T2 | SleepGuard | 2026-12-11 | 2026-12-11 |

## Where it lives

- `FeatureFlag.apneaSignsRequiresPro` (Models), off by default; remote key `apneaSignsRequiresPro` in `feature_flags`, Debug override in Debug Config.
- `ProAccessProviding` / `ProAccess` (Config, `Container.proAccess`): `hasPro` is always false until StoreKit; `FakeProAccess` in ConfigTestSupport. In Config, not Platform as first planned: Statistics doesn't depend on Platform, and "has Pro" decides what the app offers, like the flags.
- `ApneaSignsAccess` (Config): the one rule. Used by recording (`SessionRecordingController`: only `.available` listens), the Settings switch (only `.available`) and the sheet (`.locked` → `ApneaSignsLock.updateRequired`, no Apple Watch read, no Share). The card and route keep reading `apneaSigns`, which is "not hidden".
- `PauseClipCleanup` is unchanged: a locked user's clips stay until the 30-day window or "no signs".
- Shared 0.46.0: `ApneaSignsLock`, the notice, `lockedBlur` (radius 5).

## Next (StoreKit release)

- `ProAccess` over StoreKit 2 (`Transaction.currentEntitlements`, `Transaction.updates`).
- `ApneaSignsLock.subscribe(action)`: "Get Pro" on the notice opens the paywall; Restore Purchases.
- Then turn `apneaSignsRequiresPro` on.

## Access

| `apneaSigns` | `apneaSignsRequiresPro` | Has Pro | Access |
|---|---|---|---|
| off | any | any | hidden |
| on | off | any | available |
| on | on | yes | available (StoreKit release) |
| on | on | no | locked |

## Before turning `apneaSignsRequiresPro` on

- The StoreKit release (products, paywall from the notice, Restore) is live.
- Regulatory advice covers a paid version.
- Subscription or one-time purchase decided.
