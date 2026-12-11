# SleepGuard (SwiftUI · MV · SwiftData) — Architecture Deep Dive

> A presenter's reference for the SwiftUI app of the SleepGuard product family, written to be talked through with a principal iOS engineer. Every claim was checked against the code on 2026-11-19 (this app pins SleepGuardShared `0.27.0`). Where the docs and the code disagree, this file says so.
>
> Companion files: `SleepGuardShared/docs/ARCHITECTURE_DEEP_DIVE.md` (the shared core: rules, detection, kits, versioning) and `SleepGuardUIKitWay/docs/ARCHITECTURE_DEEP_DIVE.md` (the UIKit / hexagonal / white-label sibling).

---

## Table of contents

0. [Talk track](#0-talk-track)
1. [What the app is, in one paragraph](#1-what-the-app-is-in-one-paragraph)
2. [The architecture in one picture](#2-the-architecture-in-one-picture)
3. [Packages: what each holds and why it's a package](#3-packages-what-each-holds-and-why-its-a-package)
4. [Feature isolation: features never import each other](#4-feature-isolation-features-never-import-each-other)
5. [The composition root: app target, tabs, launch sequence](#5-the-composition-root-app-target-tabs-launch-sequence)
6. [Navigation: `RouterPath`, route enums, `AppRegistry`, sheets, deep links](#6-navigation-routerpath-route-enums-appregistry-sheets-deep-links)
7. [State: MV, `ViewState` enums, and why there are no ViewModels (mostly)](#7-state-mv-viewstate-enums-and-why-there-are-no-viewmodels-mostly)
8. [Dependency injection with Factory](#8-dependency-injection-with-factory)
9. [Persistence: SwiftData as the primary store](#9-persistence-swiftdata-as-the-primary-store)
10. [How it connects to SleepGuardShared](#10-how-it-connects-to-sleepguardshared)
11. [A screen end to end: the night detail](#11-a-screen-end-to-end-the-night-detail)
12. [A night end to end: recording, detection, saving](#12-a-night-end-to-end-recording-detection-saving)
13. [Concurrency (Swift 6)](#13-concurrency-swift-6)
14. [Remote configuration, widgets, push, Watch](#14-remote-configuration-widgets-push-watch)
15. [Testing](#15-testing)
16. [CI and guardrails](#16-ci-and-guardrails)
17. [How it differs from SleepGuardUIKitWay, concern by concern](#17-how-it-differs-from-sleepguarduikitway-concern-by-concern)
18. [Honest weaknesses and things a reviewer will spot](#18-honest-weaknesses-and-things-a-reviewer-will-spot)
19. [Question bank with answers](#19-question-bank-with-answers)
20. [File map](#20-file-map)

---

## 0. Talk track

| # | Topic | Sections |
|---|---|---|
| 1 | The product and the shape: modular SPM, MV, SwiftData, shared core underneath | 1–3 |
| 2 | How features stay independent (routes, registry) | 4, 6 |
| 3 | The composition root and launch | 5 |
| 4 | Why MV and not MVVM, and where the exceptions are | 7 |
| 5 | DI: from `.environment` to Factory, the macro collision, protocols for every service | 8 |
| 6 | SwiftData: add-only schema, cached score, faulting rules | 9 |
| 7 | The shared core and the four seams | 10 |
| 8 | Walk a screen and a night end to end | 11, 12 |
| 9 | Swift 6 isolation decisions | 13 |
| 10 | Tests, CI, the scripts that hold the line | 15, 16 |
| 11 | Compare with UIKitWay, then the weaknesses | 17, 18 |

The thread: **a SwiftUI-native app that leans on the framework (Observation, `@Query`, `.task`, environment) instead of re-implementing it, kept honest by compiler-enforced package boundaries, CI scripts, and a shared core that holds every rule.**

---

## 1. What the app is, in one paragraph

SleepGuard is an on-device sleep and snoring tracker for iOS 17.6+. The phone listens all night through `AVAudioEngine`; Apple's SoundAnalysis classifier plus the sound level classify each 50 ms sample as none/quiet/light/loud/epic snoring or sleep talking; a shared state machine turns samples into events, each with its own audio clip. In the morning there's a 0–100 score, a timeline, playable clips, trends, a calendar and a PDF report. It reads Watch sleep stages from HealthKit and writes nights back. It has a WidgetKit extension, Firebase Remote Config for flags, and no accounts or servers for user data. Architecturally it is **a modular Swift Package app using MV (Model–View)**: SwiftUI views own their screen state, logic lives in services and pure functions, SwiftData is read directly by views, and the rules and screen layouts come from the shared package **SleepGuardShared**.

Size: 12 local packages (~10.9k lines), the app target, the widget extension; 211 Swift Testing tests here plus 251 in the shared repo.

---

## 2. The architecture in one picture

```
                         ┌──────────────────────────────┐
                         │  App target (SleepGuard)     │  composition root: SleepGuardApp, MainTabView,
                         │  + Firebase, widget writer   │  per-tab views, AppRegistry, DeepLinkRouter,
                         └──────────────┬───────────────┘  RemoteConfigLoader (only Firebase-aware code)
   ┌───────────┬────────────┬───────────┼───────────┬───────────┬────────────────┬────────┐
Onboarding SleepSession Statistics Recordings  Settings ──► Personalization     Learn
   │            │                                    (the one allowed feature → feature edge)
   └────────────┴──── also import AudioEngine directly
                                        │
                         ┌──────────────┴───────────────┐
                         │ DesignSystem                 │  AppTheme, model→component adapters; re-exports
                         └──────────────┬───────────────┘  SleepStrings, DesignKit, ContentKit
                         ┌──────────────┴───────────────┐
                         │ Env                          │  services behind protocols, Factory container,
                         │  (no SwiftUI)                │  session lifecycle, HealthKit, detection tracker
                         └──────────────┬───────────────┘
                         ┌──────────────┴───────────────┐
                         │ AudioEngine                  │  AVAudioEngine tap, SoundAnalysis, FFT, clips
                         └──────────────┬───────────────┘
                         ┌──────────────┴───────────────┐
                         │ Models                       │  SwiftData @Models, schema + migration plan,
                         └──────────────┬───────────────┘  @Model → Night mapping, score cache, Log
                         ┌──────────────┴───────────────┐
                         │ SleepGuardShared (pinned)    │  SleepCore · SleepStrings · SleepMelodies ·
                         └──────────────────────────────┘  SleepGuardDesignKit · SleepGuardContentKit

 Routing  (leaf, SwiftUI only)  ◄── navigating features + app target     RouterDestination, SheetDestination, RouterPath
 SleepGuardWidgetsExtension     ──► Models + DesignSystem                 reads a JSON snapshot from the App Group
```

Its lineage: the structure follows **IceCubesApp** (Thomas Ricouard's open-source Mastodon client), adapted for an audio app: an audio layer instead of a network layer, no auth, SwiftData as the primary store.

---

## 3. Packages: what each holds and why it's a package

| Package | Files / lines | Depends on | Shared products | Responsibility |
|---|---|---|---|---|
| **Models** | 19 / 1.3k | — | SleepCore | SwiftData `@Model`s (`SleepSession`, `SnoreEvent`, `UserProfile`, `LifestyleLog`, …), `SleepGuardSchema` (versioned schema + migration plan), `SleepSession+Night` mapping, `SleepScoreCache`, widget snapshot types, `WidgetDeepLink`, `Log` |
| **AudioEngine** | 11 / 1.3k | Models | SleepCore | `AudioRecorder` (AVAudioEngine, interruptions, route changes), `TapProcessor` (the tap thread), `SoundAnalysisDetector`, `FFTAnalyzer`, `SnoreDetector`/`SpeechDetector` (live thresholds over shared classifiers), clip extraction and compression |
| **Env** | 37 / 3.7k | Models, AudioEngine, Factory | SleepCore, SleepMelodies | Every service behind a protocol and the Factory `Container`: `SessionManager` (facade), `SessionRecordingController`, `RealtimeDetectionTracker`, `SessionCommitter`, `UserPreferences`, `AppConfig`, `HealthKitSync`, `SnoreInterrupterPlayer`, `SessionCheckpointStore`, `PendingSessionStore`, `SessionRawLogWriter` (actor), `StorageLimitEnforcer`, `TabCoordinator`, `WatchConnectivityManager`. **No SwiftUI.** Fakes in `EnvTestSupport` |
| **Routing** | 1 / 47 | — | — | `RouterDestination`, `SheetDestination`, `RouterPath` |
| **DesignSystem** | 11 / 0.5k | Models, Factory | SleepCore, SleepStrings, DesignKit, ContentKit | The bridge to shared UI: `AppTheme`, `SleepGuardKitAdapters`, app-only views (sleep-stage section, low-battery banner, update gate); `@_exported` re-exports of strings and kits |
| **SleepSession** | 11 / 0.8k | Models, AudioEngine, Env, Routing, DesignSystem | SleepCore | Pre-start, countdown, bedside clock, session summary, melody sheets |
| **Statistics** | 10 / 0.5k | Models, Env, Routing, DesignSystem | SleepCore | Home tab: dashboard (`DashboardState`), calendar, trends, Last 7 Nights |
| **Recordings** | 22 / 2.0k | Models, Env, Routing, DesignSystem | SleepCore | Sessions list, detail (`SessionDetailModel`), clip player (`ClipPlaybackController`), sharing, PDF report |
| **Personalization** | 4 / 0.2k | Models, Env, DesignSystem | SleepCore | `BriefingController`, `BriefingSheet`, profile prompt and editor |
| **Settings** | 4 / 0.5k | Models, Env, Routing, DesignSystem, **Personalization** | (via DesignSystem) | Hosts `SettingsContent` |
| **Onboarding** | 1 / 80 | Models, AudioEngine, Env, DesignSystem | SleepCore | Hosts `OnboardingContent`; permission requests |
| **Learn** | 1 / 32 | Models, Env, Routing, DesignSystem | (via DesignSystem) | Learn tab behind the `feature_learn` flag |

**Why packages and not folders:** the compiler enforces boundaries (a stray import fails with "no such module"); only changed packages rebuild; the widget extension reuses `Models` and `DesignSystem` without copying.

**Why feature packages are so small:** each keeps only its **screen** (loading, `ViewState`, `@Query`, `@Injected` services, `RouterPath`, sheets, alerts). The **layout** comes from `SleepGuardContentKit` and the **numbers** from `SleepCore`. Package sources went from ~21k to ~10.9k lines as rules and layouts moved to the shared repo.

**Manifest shape** (Statistics, abbreviated):

```swift
dependencies: [
  .package(path: "../Models"),
  .package(url: "https://github.com/dardan0x/SleepGuardShared.git", exact: "0.27.0"),
  .package(path: "../Env"), .package(path: "../Routing"), .package(path: "../DesignSystem"),
  .package(url: "https://github.com/hmlongco/Factory", from: "3.5.2"),
],
targets: [
  .target(name: "Statistics", dependencies: [ … ],
    swiftSettings: [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self)],
    linkerSettings: [.linkedFramework("Charts")]),
```

Note `.defaultIsolation(MainActor.self)` on UI packages (section 13).

---

## 4. Feature isolation: features never import each other

`Packages/Statistics/Package.swift` lists only `Models`, `Env`, `Routing`, `DesignSystem` and Factory, so `import Recordings` in a Statistics file is a compile error. Yet the Statistics calendar must open the session detail, which lives in Recordings. It does so with a **route value**:

```swift
// Packages/Statistics/Sources/Views/CalendarSelectedNightView.swift
routerPath.navigate(to: .sessionDetail(id: session.id))
```

```swift
// Packages/Routing/Sources/Router.swift
public enum RouterDestination: Hashable, Sendable {
  case recordingDetail(id: UUID)
  case sessionDetail(id: UUID)
  case liveSession
  case trends
  case last7Nights
  case calendar
}
public enum SheetDestination: Identifiable, Hashable, Sendable { case sessionSummary, profileEditor }
```

Only the **app target** imports every feature and maps routes to screens:

```swift
// SleepGuard/AppRegistry.swift
func withAppRouter() -> some View {
  navigationDestination(for: RouterDestination.self) { destination in
    switch destination {
    case let .recordingDetail(id): SessionDetailView(sessionID: id)
    case let .sessionDetail(id):   SessionDetailView(sessionID: id)
    case .liveSession:             SleepSessionView()
    case .trends:                  TrendsView()
    case .last7Nights:             Last7NightsView()
    case .calendar:                CalendarView()
    }
  }
}
```

```
Statistics ──navigate(.sessionDetail)──► RouterDestination (Routing) ◄── AppRegistry (app) ──► SessionDetailView (Recordings)
     ✗ no import between Statistics and Recordings
```

**Why it's worth it:** no import cycles possible; changing Recordings rebuilds only Recordings and the app; Recordings can be rewritten as long as `.sessionDetail(id:)` opens something; features can move targets. Routes carry only `UUID`s, so `Routing` needs nothing but SwiftUI (`NavigationPath`).

**The one exception:** `Settings → Personalization` (Settings embeds the profile section). Declared in the manifest and documented in `AGENTS.md`; one-way, no cycle risk. If more edges appear, the shared piece moves down to a foundation package or behind a route.

**Why `Routing` is its own leaf package (ADR 0001):** routes used to live in `Env` next to the DI container. That made `Env` import SwiftUI (only for `NavigationPath`), recompiled the whole service layer (and `DesignSystem`) when a route was added, and forced anything naming a route to depend on all services. Moving them to a 50-line leaf made `Env` UI-free (and the checker keeps it so). Honest limit: features still rebuild when a route is added, because they import `Routing`; per-feature route enums would avoid that but split the contract and lose `AppRegistry`'s exhaustive `switch`. Not worth it at 6 push routes and 2 sheets.

---

## 5. The composition root: app target, tabs, launch sequence

### 5.1 `SleepGuardApp`

The `@main` `App` struct is the composition root. Relevant behaviours, from the source:

- Holds services directly as `@State` (`UserPreferences.shared`, `SessionManager.shared`, `AppConfig.shared`, `NotificationPermissionManager.shared`). The app target is the only place allowed to touch `.shared`; it doesn't even link FactoryKit.
- `init()` calls `FirebaseApp.configure()`.
- Builds the `ModelContainer` through `SleepGuardSchema.container(_:)` (versioned schema + migration plan). On failure it **deletes the store file and retries** (see 18.1).
- Debug only: `-generateMockData` seeds a month of nights.
- Body: `OnboardingView` until `hasCompletedOnboarding`, then `MainTabView`; an `UpdateGateView` overlay; **`.environment(\.theme, AppTheme.shared.designKitTheme)`** so every shared component and content view gets the theme; `preferredColorScheme` from the appearance setting.
- `.task`: refresh Remote Config; bump app-open count; refresh notification status.
- `.onAppear` launch sequence:
  1. If `SessionCheckpointStore` has a snapshot (a night killed by the system), rebuild the session and set `sessionManager.completedSession` on the next tick so the Statistics tab's observer presents the summary; otherwise clean up orphaned pending files.
  2. `Task.detached` with a fresh `ModelContext(container)` to enforce storage limits.
  3. HealthKit authorization defaults for sync and enhanced tracking.
  4. **Refresh stale cached scores** (`refreshStaleCachedScores`) before anything reads them.
  5. Write the widget snapshot.
- `.onOpenURL`: parse a `WidgetDeepLink`, hand it to `TabCoordinator.shared.open(_:)`.
- `.onChange(of: isRecording)`: idle timer off while recording. `scenePhase` `.active` → refresh config; `.background` → widget snapshot.
- `.modelContainer(sharedModelContainer)` puts the container in the environment.

### 5.2 `MainTabView`

- Tabs come from `appConfig.visibleTabsInOrder` (Remote Config can reorder or hide tabs; `feature_learn` gates Learn). `ensureValidSelection` falls back if the selected tab disappears.
- iOS 26: system `TabView` with selection bound to `TabCoordinator`; below iOS 26: a custom floating tab bar (`CustomTabBarView`) with opacity-switched content.
- The tab bar hides while recording or while the live session is visible.
- The morning briefing is a `.sheet(item:)` owned here (`BriefingController().prepareIfDue(modelContext:)`), shown once per new night.
- A processing overlay while a session is being finalized.

### 5.3 Per-tab views (`StatisticsTab`, `SessionsTab`, `SettingsTab`, `LearnTab`)

Each tab owns `@State private var routerPath = RouterPath()` and a `NavigationStack(path:)`, injects `.environment(routerPath)`, applies `.withAppRouter()`, and listens to `TabCoordinator.resetSignal` to pop to root when the selected tab is tapped again.

`StatisticsTab` carries extra app-level responsibilities (worth knowing because a reviewer will ask):
- Presents the **session summary** sheet when `sessionManager.completedSession` becomes non-nil, or **auto-saves** it through `SessionCommitter` if it was force-saved (low battery).
- Routes pending **deep links** (dropped while recording or while a sheet is up).
- Presents the profile editor sheet and the notification soft-ask.
- Starts recording after onboarding if requested.

That coupling (end-of-night flow lives in one tab's view) is the main critique UIKitWay's ADR 0001 makes, see 18.3.

---

## 6. Navigation: `RouterPath`, route enums, `AppRegistry`, sheets, deep links

```swift
@MainActor @Observable
public final class RouterPath {
  public var path = NavigationPath()
  public var presentedSheet: SheetDestination?
  public func navigate(to destination: RouterDestination) { path.append(destination) }
  public func navigateBack() { if !path.isEmpty { path.removeLast() } }
  public func navigateToRoot() { path.removeLast(path.count) }
}
```

**Rules:**
- All pushes go through `RouterPath.navigate(to:)`; each tab owns its own path.
- App-level sheets go through `SheetDestination` (`sessionSummary`, `profileEditor`).
- Screen-local modals (player, events grid, share sheet in the night detail) are enum-driven local `.sheet(item:)`, never boolean flags (`SessionDetailSheet`).
- `RouterPath` is the **only object** in the SwiftUI environment (besides `modelContext` and `theme`). Services come from Factory.

**Why `RouterPath` is in the environment and not in Factory:** a per-tab stack is exactly what environment scoping gives. In the container, `unique` scope gave each view a disconnected path and `shared`/weak scope let it deallocate. Environment is the right tool for per-subtree values.

**Sheets lose the environment.** A sheet is a separate hierarchy; `.withEnvironments()` injects a fresh `RouterPath()` into sheet content. Before Factory, every sheet had to re-inject every service, and a missing one crashed at runtime ("No Observable object of type HealthKitSync found"). Now it's one line.

**Deep links** (`sleepguard://start | session/<uuid> | last7nights`, from widgets):

```
.onOpenURL ─► WidgetDeepLink(url:) ─► TabCoordinator.open(link)  (selects .statistics, stores pendingDeepLink;
                                                                    ignored if Remote Config hides Statistics)
StatisticsTab.onChange(pendingDeepLink) ─► DeepLinkRouter.route(link, routerPath:, modelContext:)
   ─► navigateToRoot, then .liveSession | .sessionDetail(id) (only if the session still exists) | .last7Nights
```

**Testing:** `RouterPathTests` (3) cover the path object. The navigation *decisions* in views (which sheet, when) are not unit-tested; they're in `.sheet`/`.alert` modifiers. UIKitWay's comparison doc makes this point, see 17.

---

## 7. State: MV, `ViewState` enums, and why there are no ViewModels (mostly)

### 7.1 The pattern

- A data-loading view owns `@State private var viewState: ViewState` with `.loading / .empty / .loaded(…) / .error`. Impossible states (loading *and* error) are unrepresentable, which is what people really want from a ViewModel.
- `@Query`-backed screens react to the query and recompute a pure state value.
- Shared state lives in `@MainActor @Observable` services resolved from the container.
- Logic lives in services and pure functions (in `SleepCore`, or local like `DashboardState.make`).

Example, the dashboard (71 lines):

```swift
public struct StatisticsDashboardView: View {
  @Environment(RouterPath.self) private var routerPath
  @Injected(\.theme) private var theme
  @Query(sort: \SleepSession.startDate, order: .reverse) private var sessions: [SleepSession]
  @State private var viewState: ViewState = .loading

  public var body: some View {
    Group {
      switch viewState {
      case .loading: Color.clear.task { loadState() }
      case .empty:   StatisticsEmptyView(onStartRecording: { routerPath.navigate(to: .liveSession) }, …)
      case let .loaded(state):
        StatisticsLoadedView(state: state,
          onStartRecording: { routerPath.navigate(to: .liveSession) },
          onViewTrends: { routerPath.navigate(to: .trends) }, …)
      case .error: StatisticsErrorView { loadState() }
      }
    }
    .onChange(of: sessions) { _, _ in loadState() }
  }

  private func loadState() {
    viewState = DashboardState.make(from: sessions, now: Date()).map(ViewState.loaded) ?? .empty
  }
}
```

`DashboardState.make(from:now:calendar:)` is pure (no SwiftUI, no queries, no clock) and calls SleepCore's `NightDashboard.make` on `summariesWithoutEvents`, then maps nights back to models. Tested in `DashboardStateTests` with fixtures and a fixed `now`.

### 7.2 The argument for MV (have this ready)

1. **Observation (iOS 17) already tracks exactly which properties `body` reads.** A ViewModel mirroring a service adds nothing; `ObservableObject`'s "re-render on any `@Published`" was one reason people wrapped everything.
2. **SwiftUI's best tools only work inside views:** `@Query`, `@Environment`, `.task` (auto-cancelled with view identity), `withAnimation`. A ViewModel has to reimplement them.
3. **An enum gives explicit state** without a class.
4. **Logic is tested where it lives:** pure functions and services, no mocks of views.
5. **Fewer lifecycle traps:** `.task` / `.task(id:)` tie loading to identity; check `Task.isCancelled` before setting an error.
6. **DI is simpler:** `@Injected` and `@Observable` collide (8.5), so every ViewModel needs manual resolution.
7. **Fewer `@MainActor` reference types** under Swift 6.
8. **Rules an AI coding agent can follow consistently.**

**The trade-offs you concede:** presentation logic inside a view is harder to unit-test; teams with UIKit/MVVM habits may value consistency; MV degenerates into "massive views" without discipline (hence the CI 200-line limit); cross-platform shared presentation logic can justify an observable model.

### 7.3 The deliberate exceptions (state owners)

| Type | Why |
|---|---|
| `Recordings/Helpers/SessionDetailModel` | Load (with HealthKit stages + cached-score refresh), event filter, derived lists, delete. Introduced when `SessionDetailView` was split from 507 to 128 lines. Owns a `ViewState`, doesn't import `DesignSystem`, unit-tested (10 tests) with isolated stores and a fake HealthKit |
| `Recordings/Helpers/ClipPlaybackController` | Owns an `AVAudioEngine` + player node + EQ: a long-lived imperative resource with timers and callbacks. Held in `@State` |

Rule of thumb: an `@Observable` owner when the state owns an imperative resource, or a screen's state and side effects can't stay under 200 lines. "Functionally, for that one screen, `SessionDetailModel` *is* a ViewModel, and deliberately."

### 7.4 Small views, enforced

No view file over 200 lines; containers under 100; sections are dedicated `View` structs, not computed `some View` properties; sheets and alerts are enum-driven. `scripts/check-view-size.py` in CI with a ratcheting allowlist (now empty).

---

## 8. Dependency injection with Factory

### 8.1 History

1. **Before F19:** every service injected at the root with `.environment(service)`, read with `@Environment(X.self)`. Pain: sheets lose the environment; a missing injection compiles and crashes at runtime; wiring grows per service and per sheet; previews need full setup.
2. **F19:** Factory (`hmlongco/Factory` 3.5, module `FactoryKit`). 91 views moved from `@Environment(X.self)` to `@Injected(\.x)`.
3. **F22 / ADR 0002:** every factory typed by a protocol (`Factory<any SessionManaging>`), every service with a fake, no `.shared` outside the composition root.

### 8.2 Registration

```swift
// Packages/Env/Sources/Services/Container.swift
public extension Container {
  @MainActor var appConfig: Factory<any AppConfigProviding> { self { AppConfig.shared }.singleton }
  @MainActor var audioRecorder: Factory<any AudioRecording> { self { AudioRecorder.shared }.singleton }
  @MainActor var healthKitSync: Factory<any HealthKitSyncing> { self { HealthKitSync.shared }.singleton }
  @MainActor var sessionManager: Factory<any SessionManaging> { self { SessionManager.shared }.singleton }
  @MainActor var userPreferences: Factory<any UserPreferencesStoring> { self { UserPreferences.shared }.singleton }
  // … 15 main-actor services …
  var sessionRawLogWriter: Factory<any SessionRawLogWriting> { self { SessionRawLogWriter.shared }.singleton }   // actor
  var storageLimitEnforcer: Factory<any StorageLimitEnforcing> { self { StorageLimitEnforcer.shared }.singleton } // Sendable
  @MainActor var tabCoordinator: Factory<any TabCoordinating> { self { TabCoordinator.shared }.singleton }
}
extension Container {   // internal session composition
  @MainActor var sessionRecordingController: Factory<SessionRecordingController> { self { SessionRecordingController() }.singleton }
  @MainActor var realtimeDetectionTracker: Factory<RealtimeDetectionTracker> { self { RealtimeDetectionTracker() }.singleton }
}

// Packages/DesignSystem/Sources/Container.swift — Theme lives above Env, so it registers itself
public extension Container {
  @MainActor var theme: Factory<any ThemeProviding> { self { AppTheme.shared }.singleton }
}
```

18 registrations in `Env` (15 main-actor services, 2 nonisolated, `tabCoordinator`) plus `theme` in `DesignSystem` = 19. Isolation is declared **on the factory**, so the compiler checks it at every resolution site.

**Note:** the singleton factories return the existing `.shared` instances. The container is a seam layered over singletons, not a replacement for them. ADR 0002 says so plainly.

### 8.3 Three resolution styles, each with a rule

| Where | How | Why |
|---|---|---|
| Views | `@Injected(\.service) private var service` | One way only; enforced by `check-layering.py` rule 6 (a view storing `any …ing`/`any …Providing` from `init` fails) |
| `@Observable` classes | `Container.shared.x()` in `init` | The macro collision (8.5) |
| Testable non-view types (services, committers) | `init` parameters **defaulting to the container** | Dependencies visible in the signature; tests pass fakes directly |

```swift
public init(
  preferences: any UserPreferencesStoring = Container.shared.userPreferences(),
  appConfig: any AppConfigProviding = Container.shared.appConfig(),
  pendingSessionStore: any PendingSessionStoring = Container.shared.pendingSessionStore(),
  checkpointStore: any SessionCheckpointStoring = Container.shared.sessionCheckpointStore(),
  storageLimitEnforcer: any StorageLimitEnforcing = Container.shared.storageLimitEnforcer(),
  healthKitSync: any HealthKitSyncing = Container.shared.healthKitSync())
```

### 8.4 How Factory actually works (be precise if asked)

- `Container.shared` is one global instance declared `@TaskLocal`.
- Each service is a computed property returning `Factory<T>`: a key (the property name via `#function`) plus a closure.
- Resolving takes a lock, picks a closure (context override like `.onPreview` → runtime override from `register {}` → original), then asks the **scope** for a cached instance or runs the closure.
- `@Injected` is a plain property wrapper that resolves **once, when the view struct is created**. It's not a `DynamicProperty` and subscribes to nothing.
- **Views update through Observation, not Factory:** SwiftUI tracks reads on whatever `@Observable` instance `body` touches, however the view got it.
- Scopes: `unique` (default), `singleton` (all services here), `cached`, `shared` (weak), `graph`.
- Tests: `Container.shared.x.register { fake }` inside `@Suite(.container)` / `@Test(.container)` (`FactoryTesting`). Because the container is task-local, each test gets its own; tests with different fakes run in parallel.

### 8.5 The macro collision

`@Observable` rewrites stored properties to use synthesized `_name` backing storage; `@Injected` also synthesizes `_name`. Together they produce "invalid redeclaration of synthesized property". Hence `@Observable` classes resolve in `init`:

```swift
// SessionManager
public init() {
  let recording = Container.shared.sessionRecordingController()
  let detection = Container.shared.realtimeDetectionTracker()
  ...
}
// SessionDetailModel
healthKitSync = Container.shared.healthKitSync()   // "@Observable can't use @Injected (macro collision)"
```

### 8.6 Protocols for every service (ADR 0002)

- One protocol per service, named for its role (`SessionManaging`, `AudioRecording`, `HealthKitSyncing`, …), in its own file beside the concrete type.
- Shape: `@MainActor protocol P: AnyObject, Observable`, so views read through `any P` and Observation still tracks. Exceptions follow the implementation: `SessionRawLogWriting` is an `Actor` protocol; `StorageLimitEnforcing` is `Sendable`.
- Fakes in `EnvTestSupport` (15 hand-written); `UserPreferences` and `AppConfig` use the real type on a throwaway `UserDefaults` suite (`.isolated()`) because a fake re-implementing 26 properties would drift.
- **Not** behind protocols, on purpose: `SessionRecordingController`, `RealtimeDetectionTracker` (internal to `Env`, owned by `SessionManager`), `SnoreDetector`/`SpeechDetector` (helpers), `RouterPath`.

**Costs, conceded in the ADR:** protocols with one production conformer (they exist for tests and previews, not polymorphism); a wide `ThemeProviding` (41 requirements) that tests rarely replace; existential dispatch everywhere (unmeasured, not free); singletons are still singletons.

### 8.7 Why Factory over alternatives

| | `.environment` | Factory | Swinject/Resolver | swift-dependencies | Manual init |
|---|---|---|---|---|---|
| Missing dependency | Runtime crash | Compile error (every key needs a default closure) | Runtime crash | Compile error | Compile error |
| Works in sheets without re-injection | ✗ | ✓ | ✓ | ✓ | n/a |
| Per-subtree values | ✓ best fit | ✗ | ✗ | ⚠️ | ✓ |
| Boilerplate | Root + every sheet | 1 line per service | Registrations + keys | Key type + extension | Every init on the path |

So: Factory for services, environment for per-subtree navigation state and SwiftData's `modelContext`. The service-locator criticism is accepted: a view's dependencies are its `@Injected` lines, not its `init`; everything is still replaceable from outside, which is the property that matters.

---

## 9. Persistence: SwiftData as the primary store

### 9.1 Models

`SleepSession` (start/end, levels, cached score fields, relationships to `SnoreEvent`s, transformable `recordingGaps` and `sleepStageSegments`, `terminationReason`), `SnoreEvent` (timestamp, duration, intensity, category, dB, confidence, `bursts`, audio file name), `UserProfile`, `LifestyleLog`, `Melody`. Several *stored* properties use value types from `SleepCore` (`RecordingGap`, `SleepStageSegment`, `SnoreBurst`, enums), which is why changing those in the shared repo is a schema change here.

### 9.2 Schema rules

- **Add-only:** properties are only added, always with defaults; never renamed or removed (that crashes existing installs on migration).
- Every container opens through `SleepGuardSchema.container(_:)` with `SleepGuardMigrationPlan` (V1). Ready for the first change that needs a stage.
- `SleepGuardSchemaTests` include `storeWrittenBeforeTheValueTypesMovedToSleepCoreStillOpens`: a fixture store (`premove-v1.store`) written before the shared extraction, decoded after.
- Open item: CloudKit sync needs the first breaking migration (dropping `@Attribute(.unique)`).

### 9.3 Faulting and the cached score

Faulting the `events` relationship from lists crashed in production. So:

- `SleepSession` caches `cachedSleepScore`, `cachedSnoringDuration`, `cachedScoreVersion`, `hasCachedScore`.
- `refreshCachedScore(using:)` is the **single writer**: clears the flag, recomputes from `sleepInputs` (which builds a `Night` and faults events), stamps `SleepScore.cacheVersion(for:)`.
- It must be called **after `insert`** (SwiftData ignores changes made before insertion). Callers: `SessionCommitter`, `SessionDetailModel` when HealthKit stages arrive, the launch pass.
- `refreshStaleCachedScores(in:config:)` runs at launch with a predicate `endDate != nil && (!hasCachedScore || cachedScoreVersion != version)`.

```swift
static func refreshStaleCachedScores(in context: ModelContext, config: SleepScoreConfig) throws -> Int {
  let version = SleepScore.cacheVersion(for: config)
  let stale = try context.fetch(FetchDescriptor<SleepSession>(
    predicate: #Predicate { $0.endDate != nil && (!$0.hasCachedScore || $0.cachedScoreVersion != version) }))
  guard !stale.isEmpty else { return 0 }
  for session in stale { session.refreshCachedScore(using: config) }
  try context.save()
  return stale.count
}
```

### 9.4 Mapping to shared values (`SleepSession+Night.swift`)

```swift
public extension SleepSession {
  var night: Night { Night(id: id, start: startDate, end: max(endDate ?? startDate, startDate), …,
                           events: (events ?? []).map(\.nightEvent), …) }      // reads events
  var nightSummary: NightSummary { … }                                           // reads events
  /// Faulting `events` has crashed in production: for choosing nights only.
  var summaryWithoutEvents: NightSummary { NightSummary(…, score: sleepScore, snoringDuration: snoringDuration, eventCount: 0) }
}
```

Two summaries on purpose: `summaryWithoutEvents` (cached fields, no faulting) to *choose* nights (dashboard, trend); `nightSummary`/`night` only for the nights a screen actually *shows*. An unfinished session maps to a zero-length night (scores the maximum), kept from the old behaviour.

### 9.5 Deleting

`SessionDetailModel.delete(modelContext:)` deletes files while `session.events` still lists clips, deletes events with an intermediate save (avoids a SwiftData faulting crash during cascade delete), touches transformable properties to resolve faults, then deletes the session. No confirmation in the UI (18.5).

---

## 10. How it connects to SleepGuardShared

### 10.1 Which package imports what

```
SleepGuard                        SleepGuardShared
Feature packages ───────────────► SleepGuardContentKit    (via DesignSystem's re-export)
DesignSystem ───────────────────► SleepGuardDesignKit, SleepStrings, SleepGuardContentKit (re-exported)
Models, AudioEngine, Env,
Statistics, Recordings,
SleepSession, Personalization,
Onboarding ─────────────────────► SleepCore
Env ────────────────────────────► SleepMelodies
Routing ────────────────────────► (nothing)
```

`DesignSystem/Sources/Strings.swift`:

```swift
@_exported import SleepStrings
@_exported import SleepGuardDesignKit
@_exported import SleepGuardContentKit
```

So a feature needs only `import DesignSystem` for tokens, components, layouts and strings. `SleepCore` is imported explicitly where used.

### 10.2 The four seams

| Seam | Shared type | Here |
|---|---|---|
| Domain values | `Night`, `NightSummary` | `SleepSession+Night` mapping; cached score with version; lists use `summaryWithoutEvents` |
| Detection | `DetectionEngine` | `RealtimeDetectionTracker` feeds one ordered `AsyncStream` and performs outputs on the main actor |
| Theme | `Theme`, `\.theme` | `AppTheme.shared.designKitTheme` set once at the root |
| Screen content | `*Content` views | Containers load (`@Query` or a state owner), own `ViewState`, pass values/closures/slots; closures set sheet state or call `RouterPath` |

### 10.3 Two theme systems, bridged

`AppTheme` (DesignSystem) is an `@MainActor @Observable` service behind `ThemeProviding` (41 members) and injected with `@Injected(\.theme)`; it starts every token from the kit's `Theme.sleepGuard`. Shared components read the kit's `Theme` value from `@Environment(\.theme)`. The root bridges them: `.environment(\.theme, AppTheme.shared.designKitTheme)`. Consequence (ADR 0005): a preview that overrides `AppTheme` restyles only SleepGuard's own views unless it also sets the environment value. That's the residue of migrating 131 call sites without touching them.

### 10.4 Adapters keep old call sites

`SleepGuardKitAdapters.swift` adds initializers like `SessionStatsGrid(session:)`, `NightTimeline(session:)`, `SessionSummaryHeader(session:scoreConfig:)` that build kit components (which take values) from `@Model`s, so call sites didn't change during migration.

### 10.5 Binding

- `SleepGuard.xcodeproj` and every manifest: `exact: "0.27.0"` (9 manifests).
- `SleepGuard.xcworkspace` = the project + `group:../SleepGuardShared`: SwiftPM overrides the remote with the local folder (same identity).
- `scripts/bump-shared.sh <version>`: checks the tag exists on GitHub, rewrites every manifest pin, resolves the project, copies its `Package.resolved` into the workspace, re-resolves.
- The shared repo's CI builds this app's workspace against every candidate shared commit.
- **Today UIKitWay is on 0.29.0 and this app on 0.27.0.** 0.28/0.29 only added public UIKit-container pieces and title rows; this app hasn't needed them. That's what exact pins allow.

### 10.6 What stays here

Persistence and its schema rules, services and lifecycle (recording, interruptions, HealthKit, checkpoints, storage limits, widget snapshot), Factory/`@Injected`/`RouterPath`/sheets/deep links, Remote Config.

---

## 11. A screen end to end: the night detail

**Opening:** a row in the Sessions list or the Statistics calendar calls `routerPath.navigate(to: .sessionDetail(id:))`; `AppRegistry` returns `SessionDetailView(sessionID:)` on the current tab's stack.

**`SessionDetailView`** (container):
- `@Injected` theme, appConfig, userPreferences; `@Environment(\.modelContext)`.
- `@State private var model: SessionDetailModel?` created in a `.task` on first appearance (so it can use the injected config and preferences).
- Switches on `model.viewState`: `.loading` → `.task { await model.load(modelContext:) }`; `.loaded` → `SessionDetailLoadedView`; `.error` → inline error view.
- Still carries ~70 lines of a commented-out mini player "kept verbatim" (18.6).

**`SessionDetailModel.load(modelContext:)`:**
1. Fetch by id with `#Predicate`.
2. If enhanced tracking is enabled and stages are missing (or empty and the night ended over an hour ago), `await healthKitSync.fetchSleepStages(for:)` and write them to the model.
3. `session.refreshCachedScore(using:)` and `modelContext.save()` (stages change the score).
4. Sort events, detect "clip session", set `.loaded`.

**`SessionDetailLoadedView`** hosts the shared content:

```swift
NightDetailContent(
  night: night,
  summary: night.summary(using: appConfig.sleepScoreConfig),
  filters: model.filters,
  filter: $model.selectedFilter,
  onPlay: { row in activeSheet = .player(initialEvent: model.event(for: row)) },
  onShowAll: { _ in activeSheet = .events },
  onShare: { row in if let event = model.event(for: row) { shareCoordinator.shareEvent(event, in: session) } },
  stages: { SleepStagesSection(session: session, scoreConfig: appConfig.sleepScoreConfig) },
  footer: { ShortEventsButton(count: model.shortEvents.count) { activeSheet = .shortEventsPlayer } })
```

…plus `.toolbar` with the date title, PDF export (`NightReport` → `NightReportPDF.write`, behind `appConfig.isEnabled(.pdfReport)`), share-full-session (legacy recordings), delete (`model.delete` then `dismiss()`), and `.sheet(item: $activeSheet)` for player / events grid / short-events player.

**Sizes:** `SessionDetailView` 127, `SessionDetailLoadedView` 148, `SessionDetailModel` 141, `SessionShareCoordinator` 90 → about 500 lines in 4 files. UIKitWay's equivalent is about 900 lines in 14 files.

**Tests:** `SessionDetailModelTests` (10) on in-memory SwiftData with a fake HealthKit. The toolbar, sheets and delete-then-dismiss are untested (they live in view modifiers).

---

## 12. A night end to end: recording, detection, saving

```
User taps Start ─► SleepSession UI ─► SessionManager (Env, facade)
                                          ├─ SessionRecordingController  start/stop, AVAudioSession (.playAndRecord, .measurement),
                                          │                              files, checkpoints, completedSession
                                          └─ RealtimeDetectionTracker    every 50 ms: classify → .sample(input, at: now) → AsyncStream
                                                                         → DetectionEngine actor (SleepCore) → Batch → perform() on main actor
AudioRecorder (AudioEngine) ─ tap ─► TapProcessor: RMS dB, peak dB, FFT spectral score; writes the open event's .caf
                                     SoundAnalysis: snore / speech confidence

Stop ─► finishDetection(): yield .finalize, finish the stream, await the engine task (every event performed)
     ─► stop audio ─► await clip compression (.caf → .m4a)
     ─► completedSession set ─► StatisticsTab presents the summary sheet (or auto-saves after low battery)
     ─► SessionCommitter.commit: insert events + session ─► refreshCachedScore ─► save
                                ─► clear pending-file record + checkpoint ─► storage limits, HealthKit write (in a Task)
```

### 12.1 `SessionManager` composition

```swift
@MainActor @Observable
public final class SessionManager: SessionManaging {
  public static let shared = SessionManager()
  private let recording: SessionRecordingController
  private let detection: RealtimeDetectionTracker
  public init() {
    let recording = Container.shared.sessionRecordingController()
    let detection = Container.shared.realtimeDetectionTracker()
    self.recording = recording; self.detection = detection
    recording.attach(detection: detection)
    detection.recording = recording          // weak back-reference
  }
  public var isRecording: Bool { recording.isRecording }   // forwarding computed properties keep Observation working
  ...
}
```

A facade over two focused components; its public API is what features observe.

### 12.2 `RealtimeDetectionTracker`

- `processAudioLevel(...)` runs on each 50 ms tick: skips while the mic is paused for the melody (stale values would create false events), updates aggregates, classifies with `peakDB` (snoring is impulsive), **passes `spectralScore: 0`** (FFT fallback off live until validated), updates speech detection, publishes UI state at most every 200 ms, appends to the Debug raw log via an actor, then `continuation?.yield(.sample(input, at: now))`.
- `startEngine()` creates a new `DetectionEngine`, a stream, bumps `generation`, and runs `engine.run(stream) { [weak self] batch in await self?.perform(batch, generation:) ?? [] }`.
- `perform(_:generation:)` ignores batches from a replaced engine; switches over outputs: start a clip and a signpost; play the melody and return `.melodyDidStart(at:)` if it really started; stop it; close/discard clip files; mark gaps; save finalized snore/speech events into the in-progress `@Model`.
- Melody stops arrive via a notification (`.snoreInterrupterDidStop`, sender filtered to its own player) and are yielded into the same stream.
- `finishDetection()` = `.finalize` + `finish()` + await the task, called **before** the audio engine stops so the last event's clip is captured.
- `waitUntilProcessed()` = `.barrier`, mainly for tests.

### 12.3 Saving has one owner

`SessionCommitter` is the only code that saves a night; both the summary sheet and the low-battery auto-save call it. Before it existed the two paths were copies and the low-battery copy skipped cleanup, so a saved night's clips could be deleted at next launch (a data-loss bug found in the F22 review). Order matters: insert → cache score → save → *then* clear the pending-files record and checkpoint (clearing first would let a crash delete the clips or re-offer the night) → storage limits and HealthKit in a `Task`.

### 12.4 Crash safety

`SessionCheckpointStore` atomically writes a recovery snapshot during recording; `PendingSessionStore` lists the night's files and deletes them if the session is never saved. Both are cleared only after a successful save. At launch a snapshot becomes `completedSession` and flows through the normal summary.

---

## 13. Concurrency (Swift 6)

| Setting | Value |
|---|---|
| Language mode | Swift 6 everywhere (app `SWIFT_VERSION 6.0`; packages `.swiftLanguageMode(.v6)`) |
| Strict concurrency | `complete` |
| Default isolation | App target: `MainActor`. The 8 UI packages: `.defaultIsolation(MainActor.self)`. `Models`, `Env`, `AudioEngine`: none; explicit `@MainActor` on every `@Observable` service (load-bearing) |
| Escape hatches | No `@unchecked Sendable`, no `nonisolated(unsafe)`. One `OSAllocatedUnfairLock(uncheckedState:)` in `TapProcessor` |
| Async style | async/await only: no Combine, no GCD, no completion handlers |

**Where work runs:**
- **Main actor:** UI, services, SwiftData main context, detection side effects.
- **`DetectionEngine` actor:** the rules.
- **`SessionRawLogWriter` actor:** Debug raw log in chunks (JSON Lines).
- **The audio tap thread:** Apple documents only that it isn't the main thread. A closure written inside the `@MainActor` recorder would inherit main-actor isolation and **trap** at runtime under Swift 6's dynamic isolation checks. So the tap closure is `@Sendable` and everything it touches lives in `TapProcessor`, a `Sendable` type whose mutable state is behind an `OSAllocatedUnfairLock`.
- **Apple delegates** (SoundAnalysis results, `AVAudioPlayerDelegate`, WatchConnectivity) are `nonisolated`, parse synchronously, then `Task { @MainActor in … }` to mutate state.
- **Launch storage enforcement** runs in `Task.detached` with its own `ModelContext(container)` (`StorageLimitEnforcer` is `Sendable`, not main-actor).

**The migration:** 16 tasks, one package at a time, bottom layer up.

---

## 14. Remote configuration, widgets, push, Watch

- **Remote Config:** `AppConfig` (in `Env`, no Firebase dependency) holds feature flags (`feature_learn`, `.pdfReport`, `.notifications`, `.enhancedSleepTracking`, `.sleepTalkingDetection`, …), tab order and an update gate. `RemoteConfigLoader` in the app target is the **only** Firebase-aware code; it pushes values into `AppConfig`. Score weights are built in (`SleepScoreConfig.default`); only Debug builds can override them, so production scores can't be changed remotely.
- **Widgets:** the extension never opens SwiftData. The app writes `widget-snapshot.json` to the App Group at launch and on background (`WidgetSnapshotWriter` → `WidgetSnapshotBuilder` → `WidgetSnapshotStore`) and reloads timelines; timeline policy `.never`. ~24 MB peak against a ~30 MB budget. Deep links route back through `TabCoordinator`.
- **Push:** Firebase Messaging, soft-ask after 3 opens when remotely enabled.
- **Watch:** `WatchApp/` sources (WatchConnectivity), not yet an Xcode target. HealthKit stages come from the Watch via Health, not this code.

---

## 15. Testing

**211 Swift Testing tests in 7 packages** (+ 251 in the shared repo):

| Package | Tests | Highlights |
|---|---:|---|
| Models | 83 | Score cache and versioning, `@Model` → `Night` parity, episodes, widget snapshot, crash recovery, schema migration incl. the pre-move store fixture |
| Env | 63 | Detection characterization through the live tracker (13, unchanged through the actor refactor), `SessionCommitter` incl. the low-battery regression, `ServiceOverrideTests` (each fake replaces its service), `ConstructorInjectionTests`, storage limits, checkpoints, raw-log writer, recording delay |
| AudioEngine | 34 | Tap levels, FFT, classifier thresholds, clip extraction/compression |
| Statistics | 11 | `DashboardState` mapping |
| Recordings | 10 | `SessionDetailModel` load/filter/delete with fake HealthKit |
| DesignSystem | 7 | Formatters, catalog, theme override |
| Routing | 3 | `RouterPath` |

No test targets for Learn, Onboarding, Personalization, Settings, SleepSession: they host shared content, and their logic is tested in the shared repo.

**How:** `scripts/run-tests.sh [Package …]` runs `xcodebuild test` per package on a pinned simulator (`swift test` would build for macOS, and these packages are iOS). Fixtures: `ModelsTestSupport` (`TestCalendar`, in-memory `TestStore`, `SleepSession.fixture`). The app scheme can't run package tests (packages are linked as references only). Mutation checks were used on critical tests.

**Test style example:**

```swift
@MainActor @Suite(.container)
struct ServiceOverrideTests {
  @Test func sessionManagerOverride() throws {
    let fake = FakeSessionManager()
    Container.shared.sessionManager.register { fake }
    let resolved = Container.shared.sessionManager()
    try resolved.startSession()
    #expect(resolved === fake)
    #expect(fake.startCount == 1 && fake.isRecording)
  }
}
```

---

## 16. CI and guardrails

| Check | Where | Fails when |
|---|---|---|
| Tests | `tests.yml` → `run-tests.sh` (macos-26, newest Xcode 26) | Any package test fails |
| App build | `tests.yml` `app` job | App + widget fail to build in **Release** with the committed `Package.resolved` (`-disableAutomaticPackageResolution`). Release because a build-phase cycle once broke only Release |
| Layering | `layering.yml` → `check-layering.py` | (1) non-view code imports `DesignSystem`; (2) `Models`/`AudioEngine` import SwiftUI/UIKit (one allowlisted UIKit use for audio-session notifications); (3) `Env` imports SwiftUI; (4) a feature uses a service's `.shared`; (5) `print(`; (6) a view stores a service passed through `init` |
| View size | `check-view-size.py` | A view file over 200 lines, an allowlisted file growing, or a stale allowlist entry |
| Format | `quality.yml` (SwiftFormat 0.55) | Not formatted per `.swiftformat` (2-space, `--selfrequired` for Logger autoclosures) |
| Hardcoded strings | `check-hardcoded-strings.py` (diff-based) | `Text("Save")` instead of `Strings.…` |
| Strings in sync, shared compatibility | SleepGuardShared CI | Catalog/accessor drift; this app's workspace fails to build against a candidate shared commit |
| Pre-commit hook | `.githooks/pre-commit` | Formats staged Swift files |

Plus process: features F1–F26 with trackers and task IDs, one branch per task, ADRs for real trade-offs, per-session notes, `AGENTS.md`/`CLAUDE.md` as the rulebook for AI coding agents. "Machines check the rules", so agent-written and human-written code meet the same bar.

---

## 17. How it differs from SleepGuardUIKitWay, concern by concern

| Concern | SleepGuard (this app) | SleepGuardUIKitWay |
|---|---|---|
| App structure | SwiftUI `App`, `TabView`, packages per feature | `UIApplication`/`SceneDelegate`, packages per layer, one target per brand (Tuist) |
| Navigation | `RouterPath` per tab; route enums; `AppRegistry`; local `.sheet`s | Coordinators/flows; `Navigator` protocol; screens emit `Routes`; only alerts from screens |
| Screen state | `@State` + `ViewState`; `@Observable` owner for complex screens | View model per screen (no UI imports, lint-checked); UIKit controller draws |
| Domain | Services in `Env` + pure rules in SleepCore | Ports and use cases in `SleepDomain` on SleepCore types |
| Storage | `@Model`s read by views (`@Query`), services on the main context | SwiftData behind a port in a `@ModelActor`; screens never see records |
| DI | Factory; `@Injected` in views | Factory only in the shell; screens get `Dependencies` values |
| Variation | Firebase Remote Config | Static `BrandConfiguration` |
| End-of-night flow | Observed by the Statistics tab | Owned by a `RecordingFlow` from `AppCoordinator`, independent of tabs |
| Delete a night | Immediate, no confirmation | Alert confirmation, `DeleteSession` use case (record first, then clips), then pop |
| Detection driver | Main-actor tracker, 20 Hz sampler | Domain actor, one sample per capture buffer |
| Store won't open | Deletes the store file and retries | In-memory for this launch, file kept, fault logged |
| Navigation tests | `RouterPath` only | Every flow over a `NavigatorSpy` |
| Night detail | ~500 lines / 4 files | ~900 lines / 14 files |

**Where this shape is better:** less ceremony per screen; `@Query` gives live updates for free; a new developer finds a feature in one place; a small feature (Learn) is one 32-line view. It's the right default for one brand, a small team, iOS 17+.

**Where it pays later (UIKitWay's critique, and fair):** rules hid inside views and models before extraction (random briefing, English-only report, profile prompt re-rolling per redraw); dead code survives (the commented mini player); storage concerns reach screens (faulting rules, cached fields are every screen's concern); navigation decisions aren't unit-testable.

---

## 18. Honest weaknesses and things a reviewer will spot

### 18.1 The store is deleted if the container fails to open, in every build
`SleepGuardApp.sharedModelContainer` catches a container error, logs a fault, **removes the store file**, and retries. The comment says "User data loss only in dev builds", but the code isn't gated by `#if DEBUG`. In Release, a failed migration would silently wipe a user's history. UIKitWay chose the opposite (in-memory for the launch, file kept, retry next launch). Fix: gate the deletion to Debug; in Release, open in memory, surface an error, and keep the file for a fixed build.

### 18.2 Two theme systems
`AppTheme` (`@Injected`, 41-member protocol) and the kit's `Theme` (environment value), bridged at the root. It works, but a preview overriding one doesn't restyle the other. The clean end state is SleepGuard's own views reading `@Environment(\.theme)` and deleting `ThemeProviding`.

### 18.3 The end-of-night flow lives in a tab
`StatisticsTab` observes `completedSession` to show the summary or auto-save. If Remote Config hid the Statistics tab, there'd be no observer (deep links already explicitly no-op in that case). UIKitWay moved this into a flow owned by the app coordinator.

### 18.4 Service locator and resolution timing
`@Injected` resolves when the view struct is created, which SwiftUI does often (a cached singleton lookup, not free). Dependencies aren't in `init` signatures. Accepted trade-off, but say it.

### 18.5 Delete has no confirmation
The trash button deletes immediately and dismisses.

### 18.6 Dead code
`SessionDetailView` still carries a commented-out mini player and helpers "kept verbatim during the F18 split".

### 18.7 Stale docs and checks
- `docs/ProjectArchitecture.md` predates F22–F26 (says `Models` has no dependencies, `AudioEngine` holds the state machine, three tabs). `TECHNICAL_OVERVIEW.md` is current.
- `check-layering.py`'s `DESIGNSYSTEM_ALLOWLIST` names `Personalization/Sources/Engine/BriefingEngine.swift` and `QuoteBank.swift`, which no longer exist (the briefing moved to SleepCore). Harmless, but stale.
- Factory is `from: "3.5.2"` in manifests (lockfile pins it; the shared repo uses `exact:`).

### 18.8 Detection parity with UIKitWay is not live-verified
Same rules, same goldens, but UIKitWay feeds per buffer (~43–47 Hz) where this app samples at 20 Hz. This app's ADR 0003 deferred per-buffer feeding because it biases intensity upward. See the shared doc 19.1.

### 18.9 Accessibility and accuracy gaps (documented)
Dynamic Type not supported (fixed font sizes from tokens); some tap targets under 44 pt; detection precision/recall not measured against labelled nights.

---

## 19. Question bank with answers

**Q: Why MV instead of MVVM?**
On iOS 17 with Observation, a view already re-renders on exactly the properties it reads, and `@Query`/`.task`/environment only work in views. A ViewModel per screen would mirror services and reimplement those tools. State is explicit via `ViewState` enums, logic is in testable services and pure functions. The rule is "no ViewModel by default"; `SessionDetailModel` and `ClipPlaybackController` are deliberate exceptions for big stateful screens and imperative resources.

**Q: How do you test presentation logic, then?**
Extract it as pure functions over values (`DashboardState.make(from:now:calendar:)`, SleepCore's `NightDashboard`, `EventListRow.rows`) or into a state owner when it's stateful (`SessionDetailModel`). What's left in views is binding values to layout, and the layouts themselves are render-tested in the shared repo. Navigation decisions in modifiers are the honest gap.

**Q: Isn't Factory just a global service locator?**
Yes, and the ADR says so. What it buys: compile-time safety (every key has a default), no sheet re-injection crashes, one file listing every service, per-test isolated overrides via task-local containers. The rule "views only via `@Injected`, logic types via init with container defaults" keeps dependencies visible where testing needs them.

**Q: Why not swift-dependencies or TCA?**
TCA's ceremony isn't justified for a single-developer, local-only app; `ViewState` enums give explicit states. swift-dependencies would work similarly to Factory; Factory was smaller, already adopted, and the key-path + scope model fit `@Observable` services.

**Q: Why are protocols needed if there's one implementation?**
For tests and previews, not polymorphism. Without them, `register {}` needed a value of the concrete type, and `private init()` meant only `.shared` could exist, so tests flipped global singletons and ran serialized. With protocols, `SessionDetailModelTests` dropped `.serialized` and runs in parallel.

**Q: How does a view update if `@Injected` doesn't observe anything?**
Observation tracks property reads on the `@Observable` instance during `body`, regardless of how the view obtained the reference. Factory hands out the reference; Observation does the updating.

**Q: How do you avoid faulting crashes?**
Lists and the dashboard never touch `events`: they use cached fields (`summaryWithoutEvents`). Screens build `night`/`nightSummary` only for nights they show. The cache has one writer, called after insert, version-stamped and refreshed at launch.

**Q: What happens when someone changes a score coefficient?**
The config fingerprint changes, so `cacheVersion` changes, so the launch pass recomputes every stale score before any list reads it. Production can't change weights remotely (Debug-only override).

**Q: How is detection ordering guaranteed?**
One `AsyncStream` for samples, melody stops, settings and finalize, each timestamped at its source; the `DetectionEngine` actor handles them in order and awaits `perform` for each batch; melody-start feedback is applied before the next queued message; a `generation` counter discards batches from a replaced engine. Replay tests under three delivery patterns give identical output.

**Q: Why is the tap closure `@Sendable` and in a separate type?**
Swift 6 infers isolation from context: a closure written inside a `@MainActor` class is main-actor-isolated, and the audio thread calling it traps at runtime. Putting everything the tap touches in a `Sendable` `TapProcessor` with a lock makes the isolation explicit and correct.

**Q: Why is navigation state in the environment but services aren't?**
Navigation is per-subtree (one path per tab), which environment scoping models exactly. Services are app-wide singletons, which the container models exactly. Trying `RouterPath` in Factory produced disconnected or deallocated paths.

**Q: What would you change first?**
(1) Stop deleting the store in Release. (2) Move the end-of-night flow out of `StatisticsTab` into an app-level owner. (3) Collapse the two theme systems. (4) Add a delete confirmation. (5) Remove dead code and stale doc/allowlist entries. (6) Align detection sampling with UIKitWay through a shared rule.

**Q: How do you keep a big SwiftUI codebase from becoming massive views?**
CI-enforced 200-line limit (containers 100), sections as dedicated structs, enum-driven sheets, logic out of views (layering check bans `DesignSystem` imports in non-view code), and the shared ContentKit holding layouts.

**Q: How was the shared extraction done without breaking the app?**
Characterise with this app's tests → make hidden inputs parameters → move as pure functions → map at `Models` with parity tests → release, bump, delete. 27 releases adopted here; the store fixture test proves old data still decodes.

**Q: Why Firebase only in the app target?**
So packages stay testable and free of a heavy SDK; `AppConfig` is a plain service the loader pushes values into. Audio never touches Firebase.

---

## 20. File map

| Topic | File |
|---|---|
| Composition root | `SleepGuard/SleepGuardApp.swift`, `MainTabView.swift`, `StatisticsTab.swift`, `SessionsTab.swift`, `SettingsTab.swift` |
| Route → screen | `SleepGuard/AppRegistry.swift` |
| Deep links | `SleepGuard/DeepLinkRouter.swift`, `Packages/Models/Sources/Widget/WidgetDeepLink.swift`, `Packages/Env/Sources/Services/TabCoordinator.swift` |
| Remote config | `SleepGuard/RemoteConfig/RemoteConfigLoader.swift`, `Packages/Env/Sources/Services/AppConfig.swift` |
| Routes | `Packages/Routing/Sources/Router.swift` |
| DI | `Packages/Env/Sources/Services/Container.swift`, `Packages/DesignSystem/Sources/Container.swift` |
| Fakes | `Packages/Env/TestSupport/` |
| Session | `Packages/Env/Sources/Services/Session/` (`SessionManager`, `SessionRecordingController`, `RealtimeDetectionTracker`, `SessionCommitter`) |
| Audio | `Packages/AudioEngine/Sources/Engine/` (`AudioRecorder`, `TapProcessor`, `SoundAnalysisDetector`, `FFTAnalyzer`) |
| Schema, mapping, cache | `Packages/Models/Sources/Data/SleepGuardSchema.swift`, `SleepSession+Night.swift`, `SleepScoreCache.swift` |
| Shared bridge | `Packages/DesignSystem/Sources/Strings.swift` (re-exports), `Components/AppTheme.swift`, `Components/SleepGuardKitAdapters.swift` |
| Night detail | `Packages/Recordings/Sources/Views/SessionDetailView.swift`, `SessionDetailLoadedView.swift`, `Helpers/SessionDetailModel.swift` |
| Dashboard | `Packages/Statistics/Sources/Views/StatisticsDashboardView.swift`, `StatisticsLoadedView.swift`, `State/DashboardState.swift` |
| Guardrails | `scripts/check-layering.py`, `check-view-size.py`, `check-hardcoded-strings.py`, `.github/workflows/` |
| Shared binding | `SleepGuard.xcworkspace`, `scripts/bump-shared.sh` |
| Decisions | `docs/adr/0001`–`0006`, `docs/TECHNICAL_OVERVIEW.md` |
