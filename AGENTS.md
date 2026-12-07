# AGENTS.md

## Principles

Don't assume. Don't hide confusion. Surface tradeoffs.

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them — don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## Simplicity First

Minimum code that solves the problem. Nothing speculative.

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.
- Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## Surgical Changes

Touch only what you must. Clean up only your own mess.

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it — don't delete it.

When your changes create orphans: remove what YOUR changes made unused. Don't remove pre-existing dead code unless asked. The test: every changed line traces directly to the request.

## Design Compliance

**The design file at `designs/SleepGuard.pen` is the single source of truth for all UI.**

Before implementing or modifying ANY view:
1. Read the relevant screen(s) from `designs/SleepGuard.pen` using Pencil MCP tools.
2. Extract screenshots of the design for visual reference.
3. Match colors, typography, spacing, corner radius, and component structure exactly.
4. Use the design tokens (variables) defined in the .pen file — never hardcode values that differ.

**Design tokens (from `designs/SleepGuard.pen`; in code they come from the shared kit's `Theme.sleepGuard`, read from the SwiftUI environment):**
- `bg-primary`: `#000000`
- `bg-secondary`: `#1C1C1E`
- `bg-card`: `#2C2C2E`
- `bg-elevated`: `#3A3A3C`
- `accent`: `#5E9CFF`
- `text-primary`: `#FFFFFF`
- `text-secondary`: `#ABABAB`
- `text-tertiary`: `#8E8E93`
- `text-dim`: `#FFFFFF66`
- `score-green`: `#30D158`
- `score-amber`: `#FF9F0A`
- `score-red`: `#FF453A`
- `snore-quiet`: `#8E8E93`
- `snore-light`: `#FF9F0A`
- `snore-loud`: `#FF453A`
- `radius-card`: `16`
- `radius-small`: `12`
- `font-body`: `Inter`

If a design token is missing for a property, derive it from the screenshot or ask. Never guess a color or radius that contradicts the design.

**Open:** `bg-card` is `#22232B` in code and in the shared kit (what ships); the list above says `#2C2C2E`. Settle it against the `.pen` file before relying on either.

**Shared design kit (ADR 0005).** Tokens and presentational components live in `SleepGuardDesignKit` in `../SleepGuardShared`, used by SleepGuard and SleepGuardUIKitWay. A file that uses it imports it (`import SleepGuardDesignKit`). There is one theme system (ADR 0009): the app root sets `.environment(\.theme, .sleepGuard)` and every view, ours and the kit's, reads `@Environment(\.theme) private var theme` (`theme.palette.accent`, `theme.radii.card`, `theme.scoreColor(_:)`, `theme.palette.eventColor(_:intensity:)`). A preview restyles everything by setting the environment value. Build kit components from SwiftData models through `DesignSystem/Sources/Components/SleepGuardKitAdapters.swift`. A change to a kit component is a shared release (tag, then `scripts/bump-shared.sh`) and reaches both apps.

## Localization (Non-Negotiable)

**All user-facing strings must be localized. Never hardcode text in views.**

### Where strings live
- **Source of truth**: `../SleepGuardShared/Sources/SleepStrings/Resources/Localizable.xcstrings`
- **Generated accessor**: `../SleepGuardShared/Sources/SleepStrings/Strings.swift` (auto-generated — never edit manually; files import `SleepStrings`)
- **Helper file**: `../SleepGuardShared/Sources/SleepStrings/Resources/Strings.txt` (optional staging area)

### Key format
Use lowercase dot-notation that describes the context:
```
feature.subfeature.element.purpose
```
Examples: `action.save`, `settings.theme.dark`, `session.summary.title`

### Adding a new string

**Option A — direct edit (preferred for one-off additions):**
1. Open `../SleepGuardShared/Sources/SleepStrings/Resources/Localizable.xcstrings`
2. Add the entry following the existing JSON structure with `"extractionState": "manual"`
3. Run `python3 scripts/generate-strings.py` to regenerate `Strings.swift`

**Option B — via Strings.txt (preferred for batch additions):**
1. Open `../SleepGuardShared/Sources/SleepStrings/Resources/Strings.txt`
2. Add entries in one of these formats:
   ```
   key
   key = value
   "key" = "value"
   ```
3. Run `python3 scripts/generate-xcstrings.py`
   - This merges entries into `Localizable.xcstrings`
   - Then auto-runs `generate-strings.py` to update `Strings.swift`

### Using strings in code
Always reference strings through the generated `Strings` enum (`SleepStrings`, declared by the target):
```swift
import SleepStrings

Text(Strings.actionSave)
Text(Strings.settingsThemeDark)
```

**Forbidden:**
```swift
Text("Save")                           // ❌ Hardcoded
Text("Dark")                           // ❌ Hardcoded
String(localized: "action.save")       // ❌ Bypassing Strings.swift
```

**Allowed exceptions:**
- Non-user-facing strings (debug prints, internal keys)
- Purely decorative punctuation in layout (`Text("·")`, `Text("|")`)
- Numeric/format interpolations that have no semantic value

### Verification
Before marking any UI task complete, grep the changed files for hardcoded string literals inside `Text(...)`, `Button(...)`, or `navigationTitle(...)` calls. Every user-facing literal must trace back to `Strings.`.

## Working Style

- Enter plan mode for any non-trivial task (3+ steps or architectural decisions). Think before building.
- If something goes sideways mid-task, STOP and re-plan. Don't keep pushing a broken approach.
- When given a bug report: just fix it. Read logs, trace the error, resolve it. Don't ask for hand-holding.
- Never mark a task complete without proving it works — build it, check acceptance criteria, ask "Would a staff engineer approve this?"

## Response Rules

- No filler. Start every response with the answer — no "Great question!" or "Certainly!"
- Match response length to task complexity. Never pad or restate.
- Flag uncertainty about facts, libraries, or technical details before proceeding.
- Before any destructive action (deleting files, overwriting code, dropping data), list what will be affected and wait for explicit yes — prior mentions are not confirmation.

## AI Skills (Installed)

Vendored agent skills live in `.claude/skills/` (MIT licensed, LICENSE files included). Read before trusting; project rules in this file win on any conflict.

| Skill | Source | Use for |
|-------|--------|---------|
| `swiftui-expert-skill` | [AvdLee/SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill) @ `204dba7` | SwiftUI correctness: state, composition, modifiers, lists, sheets, deprecated-API migration. Topic-routed references; hard correctness checklist in its SKILL.md. |
| `swiftui-view-refactor` | [Dimillian/Skills](https://github.com/Dimillian/Skills) @ `05ba982` | Splitting views: dedicated subview types over computed `some View` helpers, stable view trees, MV-over-MVVM (matches our no-ViewModels rule). |
| `swiftui-performance-audit` | [Dimillian/Skills](https://github.com/Dimillian/Skills) @ `05ba982` | Render/scroll/CPU audits: code-smell catalog first, profiling intake second. |

Notes:
- The skills are advisory and non-opinionated by design; where a skill's style suggestion (e.g., view property ordering) conflicts with project conventions, project conventions apply.
- Known conflicts. Ignore the skill's advice and its example code here:
  - **Dependency injection.** The skills inject services through `@Environment(Model.self)` (`swiftui-view-refactor` §2 and `references/mv-patterns.md`, `swiftui-expert-skill` `references/environment-patterns.md`) or pass them to a view through `init` (`swiftui-view-refactor` §5). Here, views use `@Injected(\.service)` and never take a service through `init`; `@Environment` is only for `RouterPath`, `theme` and SwiftUI system values (see Dependencies).
  - **Localization.** `swiftui-expert-skill` `references/localization.md` recommends string literals in `Text("…")` and `String(localized:)` outside views. Here, every user-facing string goes through `Strings.` (see Localization).
  - **Stable view tree.** `swiftui-view-refactor` §4 warns against switching branches at the root of `body`. A container view's `switch viewState` is the intended pattern here; apply the advice inside the state views.
  - **View size.** `swiftui-view-refactor` splits at ~300 lines; the limits here are 200 per view and 100 per container.
  - **View models.** The skill's §5 view model setup (dependencies through `init`) doesn't apply. A state owner resolves its collaborators as described in Dependencies.
- `swiftui-expert-skill` bundles Instruments trace tooling (`scripts/`). Consent rules: prefer app-scoped `--attach`/`--launch`; system-wide recording requires explicit user approval; treat traces as sensitive.
- To refresh: re-clone upstream at a new commit and re-copy, updating the pinned hashes here.

## SwiftUI Rules

These are non-negotiable. They come from production patterns in apps like IceCubesApp.

### State

- **No ViewModels by default.** Use `@State` with a `ViewState` enum directly in the view. The view IS the view model.
- The deliberate exception is an `@Observable` state owner (`SessionDetailModel`, `ClipPlaybackController`): add one only when the state owns an imperative resource (audio engine, timers, callbacks), or when a screen's state and side effects can't fit in a view under 200 lines. Never one per screen by reflex. It holds the `ViewState`, doesn't import `DesignSystem`, and is unit-tested.
- A view that loads asynchronously defines a `ViewState` enum: `.loading`, `.loaded`, `.error`, plus `.empty` when the screen has an empty state. No boolean soup (`isLoading`, `hasError`, `isEmpty`). A view backed only by `@Query` has no loading phase, so it reads the query directly and needs no enum.
- `@State` for view-local. Shared services resolve from the container (`@Injected`). `@Environment` only for `RouterPath`, `theme` (the kit's `Theme` value, ADR 0009) and SwiftUI system values. Nothing in between.
- Never nest `@Observable` inside another `@Observable`. It breaks observation.
- Wrap state transitions in `withAnimation` when they affect the UI.

### Dependencies

- **Views** (`Sources/Views/`, `Sources/Components/`) resolve shared services with `@Injected(\.service)` from the Factory container and never take a service through `init`, not even to pass it down to a child. Why: views aren't unit-tested, the container already lets previews and tests swap a service, and one way to get a dependency keeps 100+ views consistent. Enforced by `check-layering.py` (rule 6).
- **Non-view types with logic worth testing** (the services in `Services`, `@Observable` state owners like `SessionDetailModel`, helpers like `CustomMelodyRecorder`) do the opposite: they take collaborators as `init` parameters that default to the container, so a test passes fakes directly (see `SessionCommitterTests`).
- Shared services are singletons with `.shared`, usually `@MainActor @Observable` (the exceptions are `SessionRawLogWriter`, an actor, and `StorageLimitEnforcer`, which is `Sendable`: their factories aren't `@MainActor`). Each package registers its own services in a `Container` extension: session services in `Packages/Services/Sources/Services/Container.swift`, `appConfig`/`userPreferences` in Config, `healthKitSync` in Health, haptics/notifications/Watch in Platform, `tabCoordinator` in Routing, `theme` in DesignSystem. Features and DesignSystem never access an app service's `.shared` (enforced by `check-layering.py`). Services take collaborators as init parameters defaulting to the container (`init(preferences: any UserPreferencesStoring = Container.shared.userPreferences())`), so dependencies are visible and replaceable in tests.
- **Every service sits behind a protocol** (ADR 0002) named for its role (`HealthKitSyncing`, `AudioRecording`, `UserPreferencesStoring`, …), declared in its own file named after the protocol, next to the concrete type (`AudioRecording.swift` beside `AudioRecorder.swift`). Factories are typed `Factory<any P>` and resolve `.shared`. The one exception is Services's internal session composition (`sessionRecordingController`, `realtimeDetectionTracker`): these are concrete types owned only by `SessionManager`, so they are constructed in the factory and never used outside Services. Inits are public, never `private`. Pass services around as `any P`, never as the concrete type.
- **Every protocol has a test double** in its package's TestSupport (`ServicesTestSupport`, `HealthTestSupport`, `PlatformTestSupport`, `RoutingTestSupport`; `FakeX`). The exceptions are the `UserDefaults`-backed stores (`UserPreferences.isolated()`, `AppConfig.isolated()` in `ConfigTestSupport`, the real type on a throwaway suite). Tests override with `Container.shared.x.register { fake }` inside `@Suite(.container)` / `@Test(.container)` from `FactoryTesting`, so registrations are scoped per test.
- `@Observable` classes must NOT use `@Injected` — both macros synthesize underscore backing storage and collide (compile error). Like every non-view type, they take collaborators as `init` parameters defaulting to the container (`healthKitSync: any HealthKitSyncing = Container.shared.healthKitSync()`), never `Container.shared.x()` inside the init body (F27-T14). So outside views there is one style, visible in the signature. Exceptions: `AudioRecorder` takes only its clips folder (`AudioRecorder.shared`, built in Services, is what the factory returns), and a `Sendable` type that can't hold a main-actor service resolves it at the call (`StorageLimitEnforcer`).
- Nonisolated code (Apple delegate methods, detached tasks) resolves via Factory's global `dependency(\.service)` — property wrappers are MainActor-bound.
- The app target is the composition root: `SleepGuardApp`/`MainTabView` hold `.shared` references directly. FactoryKit is not an app-target dependency.
- `RouterPath` is the deliberate exception — it stays SwiftUI `.environment` (tab-owned navigation stacks). Sheets receive it via `.withEnvironments()` (RouterPath-only).

### Navigation

- All navigation goes through `RouterPath`. No manual `NavigationLink(destination:)`.
- Every screen is a case in `RouterDestination` (push) or `SheetDestination` (a tab's modal). App-level modals (end-of-night summary, soft-ask, briefing) are `RootPresentation`s, owned by `SessionFlowHost` at the root and ordered by `RootPresentationPolicy` (ADR 0007).
- Each tab owns its own `RouterPath`. Navigation never leaks across tabs.

### Concurrency

- `async/await` everywhere. No Combine, no GCD, no completion handlers.
- `.task { }` for data loading. `.task(id:)` when load depends on a changing value.
- `Task { }` only in event handlers (`onChange`, button actions).
- Always check `Task.isCancelled` before setting error state.
- Launch work runs from the app root's `.task`, in order (`SleepGuardApp.runLaunchMaintenance`). Long SwiftData passes run on the main context in batches that save and `await Task.yield()` (`refreshStaleSummaries`): saves from a background context don't refresh objects `@Query` screens already hold. Never `Task.detached` around a `ModelContext`. A task that must outlive its caller (`SessionCommitter.commit`'s follow-up) is owned by the service that starts it and returned so tests can await it.
- **Swift 6 everywhere**: language mode v6 + strict concurrency complete. Sendable/isolation violations are compile errors — fix them properly (value types, `let`, `nonisolated`), never `@unchecked Sendable`.
- **Isolation split**: explicit `@MainActor` on all `@Observable` classes in Models/Services/Config/Health/Platform/AudioEngine (load-bearing — no package default isolation); the 8 UI packages declare `.defaultIsolation(MainActor.self)` and the app target sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.
- **Moving code across that split changes its isolation silently (F27-T16, review Q53).** Domain and value types never live in a default-MainActor package: a pure helper moved into one becomes main-actor isolated (callers from an actor now need `await`), and a view model moved out of one loses its isolation. Types used across modules state their isolation explicitly (`@MainActor`, `nonisolated`, `Sendable`) instead of relying on a package default.
- Value types are `Sendable` with immutable `let` properties. SwiftData `@Model` classes are never Sendable — destructure their Sendable fields (`id`, `Date`, bursts) before crossing into `@Sendable`/detached closures.
- Apple delegates (WCSession, SNResultsObserving, AVAudioPlayerDelegate) are nonisolated: mark methods `nonisolated`, parse payloads synchronously, `Task { @MainActor in }` for state mutation. See `docs/architecture/concurrency.md`.
- **Live detection is one ordered stream into an actor** (ADR 0003). Detection rules live only in pure shared code: the `DetectionStateMachine`, and the per-sample `SnoreClassifier` / `SpeechClassifier` with the sensitivity presets (`SnoreClassifier.preset`, `DetectionSensitivity.minEventDuration`), applied to each sample by `LiveSampleClassifier`, which the tracker holds (the same as SleepGuardUIKitWay's). The detection inputs are shared too: `AudioLevels` (RMS / peak dB), `SpectralFeatures` (from the FFT's magnitudes) and `SoundClassLabels` (which SoundAnalysis classes count as snoring and talking) (`SleepCore`, in the shared `SleepGuardShared` repo): no clock, no singletons, no SwiftData. Anything that changes detection state (sample, melody start/stop, settings, session end) goes into the `DetectionEngine` stream as a timestamped `Message`; never mutate detection state from a side path. Side effects stay on the main actor in `RealtimeDetectionTracker.perform`. Thresholds are durations, not sample counts. A change to detection output must re-record the replay goldens on purpose (`scripts/record-replay-goldens.sh`) and explain the diff.
- **Logging: never `print`.** Use `Log.<category>` (`audio`, `detection`, `session`, `interrupter`, `storage`, `playback`, `health`, `app`, and `Log.signposter`; `os.Logger`, SleepGuardShared's `SleepLogging`, imported where it is used). `.debug` for traces, `.info` milestones, `.notice` notable state, `.error` failures, `.fault` should-never-happen. Strings are private by default; add `privacy: .public` only for values that can't identify the user. Logger interpolations are autoclosures, so instance properties need `self.` (SwiftFormat keeps it via `--selfrequired`). Enforced by `check-layering.py`.

### Views

- Views are small, focused, and composable. Extract when a view does two things.
- Container views load data. Child views are presentational (receive data via init).
- Loading states use redacted placeholders, not spinners.
- Pull-to-refresh fires haptics via `HapticManager`.
- Platform branching: `#if !os(visionOS)` for custom backgrounds.
- **Accessibility (F23-T11):** icon-only buttons use `Label(Strings.x, systemImage:).labelStyle(.iconOnly)`, never a bare `Image`. A custom-drawn view (`Canvas`, shapes, gauges) gets one element with `.accessibilityLabel` + `.accessibilityValue`; a card that shows a value and a title reads as one element (`.accessibilityElement(children: .ignore)`). Purely decorative visuals are `.accessibilityHidden(true)`. Spoken text lives under `a11y.*` keys.

### View Componentization (Hard Limits)

These thresholds prevent monolithic views. Enforce them during implementation and code review.

**File size limits:**
- No view file should exceed **200 lines**. If it does, split it.
  Enforced in CI by `scripts/check-view-size.py` (`Sources/Views/`, `Sources/Components/`, the app target). Existing offenders sit in its `ALLOWLIST` with a reason and a line ceiling; they may shrink, never grow. Never add a new entry to get a PR through: split the file.
- A container view (with `switch viewState`) should be **≤100 lines**. State views (`.loading`, `.empty`, `.loaded`, `.error`) live in separate files.

**What to extract into separate files:**
- State-specific views: `[Feature]EmptyView`, `[Feature]ErrorView`, `[Feature]LoadedView`
- Reusable rows/cards: `[Feature]RowView`, `[Feature]StatCard`, `[Feature]EventRow`
- Full-screen overlays: `AlarmOverlayView`, `PermissionOverlayView`
- A view that only takes values and draws them: the shared repo, so both apps use one copy. A component goes in `SleepGuardDesignKit`; a screen's loaded layout (screen content) goes in `SleepGuardContentKit`. A SleepGuard-only piece used by 2+ packages (it reads models or services): `DesignSystem`
- **Three layers (ADR 0006).** Components and screen content are shared; the screen stays in its feature module (`Packages/Features`): loading and `ViewState`, `@Query`, `@Injected` services, `RouterPath`, alerts and sheets, the header. The test: if a view can be rendered from plain values alone, it is shared. A container loads, maps models to `SleepCore` values (`summary` for lists, `night` for what a screen shows) and hands the content those values and closures. A SleepGuard-only extra goes into shared content through an optional value or a `@ViewBuilder` slot. `DesignSystem` is this app's bridge to the shared code (model adapters, the `Theme` extensions), not a design system of its own.

**What stays inline (fine as private computed properties):**
- Simple headers, badges, or labels under 10 lines
- One-off buttons that are not reused
- Private helper formatting functions

**Computed `some View` boundaries (review rule):**
- A computed `some View` property shares its parent's invalidation boundary — it reorganizes code but does not reduce re-evaluation cost. Prefer a dedicated `View` struct when the section is complex (> ~20 lines), reads `@State`/`@Observable`/environment values, or is built per-item inside a `ForEach` (changing parameters per call).
- Small, static sections (no state reads, no parameters) may stay as computed properties.
- During review, run: `grep -rnE '^\s+(private )?var \w+: some View' Packages --include='*.swift'` and check new/changed hits against this rule.

**Duplication rule:**
- If the same view struct appears in 2+ files, extract it immediately: to the shared repo if it only draws values (kit for a component, content kit for a screen's layout), otherwise to `DesignSystem`. Do not copy-paste view code, and don't copy a shared view into this repo.

### Packages

- **Features are targets in one package**, `Packages/Features` (one module per feature, imported by name; ADR 0011). A feature never imports or declares another feature. Only: Models, AudioEngine, Config, Health, Platform, Services, Routing, DesignSystem, each only if the feature uses it. No feature-to-feature edge exists today. Every import must be declared in the target's manifest, a sibling target included: `scripts/check-imports.py` (CI) fails on a module that is only visible transitively and on a feature target that declares another feature. **No `@_exported import`** (F27-T26): it hides where a type comes from and what a target depends on. A file imports every module it uses (a shared product too: `SleepStore`, `SleepLogging`, `SleepStrings`, the kits) and its target declares it; `check-layering.py` (rule 7) rejects a re-export.
- **Behaviour both apps need lives in the shared repo, behind each app's own protocol.** What a night looks like in Apple Health is `SleepHealthKit`'s `HealthKitSleep`; the raw log on disk is `SleepFiles`' `RawLogFile`; the settings both apps have are `SleepPreferences` stored by `SleepSettings`' `PreferencesDefaults`. `HealthKitSync`, `SessionRawLogWriter` and `UserPreferences` wrap them with this app's state, DI and logging, as SleepGuardUIKitWay's adapters do. A bug in that behaviour is fixed once, there. Protocols, DI and isolation stay per app. The same holds for audio (`SleepAudioKit`: capture, compression, playback, waveform, spectrum, extraction, melodies, behind `AudioRecording` and the players), the stored nights (`SleepStore`), logging (`SleepLogging`), the file layout and files (`SleepFiles`: `StorageLocation`, checkpoint, profile, survey answers, clips folder) and the start notification (`SleepNotifications`); see ADR 0010.
- **Night rules live in the shared repo.** The stored nights are SleepStore's `NightRecord` / `NightEventRecord`; their `night` value feeds `SleepCore`, and SleepGuard's reads (`NightRecord+SleepGuard.swift`, `SnoringEpisode`) call it. Change how a night adds up there, not here; this repo's Models tests are the parity check.
- **Statistics rules live there too.** The dashboard, trends, calendar and Last 7 Nights numbers come from `SleepCore`'s `NightDashboard`, `ScoreTrend`, `NightPeriod`, `CalendarMonth` and `NightDay`, on `NightSummary` values. Choose nights with `summaryWithoutEvents` (cached fields, no faulting) and build `nightSummary` (reads events) only for the nights a screen shows.
- **Snoring Patterns describes sounds (ADR 0012).** The rules are `SleepCore`'s `SnoringPatterns`. Never add a score, a risk level, good/bad colours or a doctor note that depends on the results.
- **Playback rules live there too.** `ClipPlaybackController` keeps the audio engine; which clip is current, the joined timeline, seeking, auto-advance and the enhanced-audio boost and filter frequencies are `SleepCore`'s `ClipPlaylist`, `PlaybackGain` and `PlaybackEnhancement`.
- **Shared repo.** `../SleepGuardShared` (its own git repo, checked out next to this one) holds code shared with the other SleepGuard apps: `SleepCore` (the night rules — episodes, snoring duration, stage stats, score inputs — on shared `Night` values; sleep score; detection state machine; the plain value types stored in the models), `SleepStrings` (the string catalog), `SleepGuardDesignKit` (tokens and components, ADR 0005) and `SleepGuardContentKit` (screen content, ADR 0006). Packages depend on a released version (`.package(url: …SleepGuardShared.git, exact: "x.y.z")`) and `import SleepCore` where they name its types.
  - **Building against the pinned release** is the default everywhere: `SleepGuard.xcworkspace` holds only the project, which declares SleepGuardShared (exact pin, under Package Dependencies) and links the products the app and widget targets import; `check-imports.py` checks those targets too. **To try unreleased shared code,** add `../SleepGuardShared` to the workspace in Xcode (drag the folder into the navigator): Xcode uses it instead of the pin until you remove it. Never commit that workspace change. From the command line, build through a throwaway workspace outside the repo that lists both (see Build & Report). Never edit the manifests to a path.
  - **Releasing a shared change:** in the shared repo, run its tests, commit, push, tag (`git tag -a 0.2.0 -m "…" && git push origin 0.2.0`); here, `sh scripts/bump-shared.sh 0.2.0`, run the tests, commit the manifests, the project file (its pin) and both `Package.resolved` files.
  - A change there changes every app. See `docs/adr/0004-shared-repo.md`.
- Navigation types (`RouterDestination`, `SheetDestination`, `RouterPath`, `RootPresentation`, `TabCoordinator`) live in the `Routing` package, not `Services`. `Services` must not import `SwiftUI` or `Routing` (enforced by `check-layering.py`). See `docs/adr/0001-routing-package.md`.
- **Imports are internal by default** (`InternalImportsByDefault` in every package, F27-T12). Write `public import X` only in a file whose public API exposes X's types; everything else stays `import X`, so a dependency's symbols never leak to clients. Undeclared modules are a separate leak, caught by `scripts/check-imports.py`.
- **Services are split by reason to change (ADR 0008):** `Config` (remote config, preferences), `Health` (HealthKit), `Platform` (haptics, notification permission, Watch; the only UIKit services), `Services` (the recording night: session manager, controller, detection tracker, committer, stores, raw log, storage limits, interrupter, delay, melody storage). New code goes in the package whose reason to change it shares.
- Architecture decisions are recorded in `docs/adr/` (`NNNN-slug.md`: context, decision, consequences with honest limits, alternatives). Write one when a task changes a boundary, a rule in this file, or a trade-off a reviewer would question.
- The app target is the only place that imports everything.
- 2-space indentation. Enforced by `.swiftformat`.

### UI Dependencies in Non-View Code

View files (`Sources/Views/`, `Sources/Components/`) own everything visual:
`Theme`, `Strings` label mappings, colors, fonts. Non-view code must not.

- State owners, helpers, services, and models must NOT import `DesignSystem`
  for UI chrome. Helpers expose logic (enums, predicates, state); the view
  maps to `Strings`/`Theme`.
- Core packages (`Models`, `AudioEngine`) must not import `SwiftUI`/`UIKit`/
  `DesignSystem` at all.
- No exceptions: the audio session's observation is SleepGuardShared's
  `SleepAudioKit` (`CaptureEngine`).
- Enforced by `scripts/check-layering.py` on every push/PR
  (`.github/workflows/layering.yml`). Run locally before committing non-view
  code: `python3 scripts/check-layering.py`.

## SwiftData Schema Rules

SwiftData lightweight migration is automatic for additive changes, but **removing or renaming properties will crash on launch** for existing users. Follow these rules to keep the schema future-proof without migration plans.

### Safe changes (no migration needed)
- **Add new stored properties with default values** — SwiftData auto-migrates
- **Add new optional properties** — auto-migrates
- **Add new model types** — auto-migrates
- **Add new `@Relationship` properties** — auto-migrates

### Breaking changes (will crash existing installs)
- **Removing a property** from a `@Model` class
- **Renaming a property**
- **Changing a property's type** (e.g. `Int` → `Double`)
- **Changing non-optional to optional** without a default
- **Removing a model class entirely**

### Defensive schema policy
> **Never remove or rename a `@Model` property. Only add new ones with defaults. If a property is no longer needed, deprecate it in code but leave it in the schema.**

SwiftData ignores unused columns in the persistent store. This is the only zero-migration way to evolve schemas.

### Versioned schema (F22-T11, shared since F27-T24)
The schema is SleepGuardShared's `SleepStore` (`NightRecord`, `NightEventRecord`; the same records SleepGuardUIKitWay stores), imported where it is used. Every `ModelContainer` (app and `TestStore`) opens through `SleepStoreSchema.container(at:)`, which attaches `SleepStoreMigrationPlan`; the app opens `SleepGuardStorage.location.storeURL` through `SleepStore.open(at:appVersion:)` (a backup per version, never deleted on failure). Today the plan has one version (`SleepStoreSchemaV1`) and no stages. Additive changes still need nothing: keep following the policy above. A schema change is a shared release and reaches both apps.

**Adding V2** (only for a change the policy above forbids), in the shared repo:
1. Freeze V1: copy the current record classes into `SleepStoreSchemaV1` as nested types, unchanged, and make `models` list those copies.
2. Declare `SleepStoreSchemaV2` (version `2.0.0`) listing the live classes, then make the change on the live classes.
3. Append V2 to `SleepStoreMigrationPlan.schemas` and add a `MigrationStage` (`.lightweight` if SwiftData can infer it, `.custom` otherwise). Point `SleepStoreSchema.Current` at V2.
4. Add a test in `SleepStoreTests` that writes a V1 store on disk and opens it through the plan with every row intact.
5. Verify on a simulator in each app that holds real pre-change data before merging.

### The stored summary on `NightRecord`
`NightRecord` stores its summary so lists never read `events` (faulting `session.events` has crashed in production):

```swift
public var score = 0
public var snoringDuration: TimeInterval = 0
public var eventCount = 0
public var loudestIntensityRawValue: String?
public var scoreVersion = ""   // SleepScore.cacheVersion(for:) of the formula + config; "" = none
```

These are **necessary** — do not remove them. `summary` reads only them; `night` reads `events`. The version stamp makes a summary stale when the formula or `SleepScoreConfig` changes; `NightRecord.refreshStaleSummaries(in:config:)` recomputes stale nights at launch.

**Rules when modifying nights:**
- Never write the summary fields by hand. `refreshSummary(using:)` (shared) is their single writer: it recomputes from events and stamps the version.
- A night is stamped when it stops (the summary sheet) and again by `SessionCommitter` after `modelContext.insert(session)`; the caller saves.
- Saving a finished night goes through `SessionCommitter` only. Any code that changes a night after its initial save (e.g. `SessionDetailModel` adding `sleepStages` from HealthKit) calls `refreshSummary(using:)` before `modelContext.save()`.
- The raw recording and its log aren't stored on the record: `rawAudioFileName` / `rawLogFileName` find them by the night's id (`RawRecording`).

## Architecture Reference

Read these docs when building features. Reference only what you need per prompt. `docs/TECHNICAL_OVERVIEW.md` (in the repo) is the verified whole-system reference; the `docs/architecture/` notes are local only (gitignored). If a note disagrees with this file, this file wins.

| Doc | When to Read |
|-----|-------------|
| `docs/TECHNICAL_OVERVIEW.md` | Whole-system reference: packages, detection, score, DI, CI |
| `docs/architecture/INDEX.md` | Quick orientation |
| `docs/architecture/feature-template.md` | Building any new feature |
| `docs/architecture/navigation.md` | Adding routes, sheets, deep links |
| `docs/architecture/state.md` | State management questions |
| `docs/architecture/dependencies.md` | DI, shared services, environment |
| `docs/architecture/views.md` | UI composition, styling |
| `docs/architecture/concurrency.md` | Swift 6 isolation, async patterns, cancellation |
| `docs/architecture/modules.md` | Package structure, isolation |
| `docs/architecture/rules.md` | Audit code against rules |

## Workflow

Follow `docs/CODING_WORKFLOW.md` for the full development process. The core loop:

```
SESSION START
  1. Read docs/FeatureTracker.md — know project state instantly
  2. Read Notion tasks (Kanban, blockers, Sprint Log)
  3. Pick highest priority unblocked task

PER TASK (one prompt does all of this)
  4. Write prompt with BEFORE CODING + IMPLEMENTATION + AFTER VERIFIED
     ├─ Before:  Local tracker + Notion → "In Progress"
     ├─ Code:    Build the thing, verify with XcodeBuildMCP
     └─ After:   Local tracker + Notion → "Done", check unblocked
  5. Review output, fix if needed

FEATURE COMPLETE
  9. Create docs/features/f#-name.md
  10. Update TECHNICAL_OVERVIEW.md
  11. Set feature "Done" in Notion

SESSION END
  12. Update Sprint Log in Notion
  13. Final sync FeatureTracker with Notion
```

## Local Tracker (Auto-Updated)

Kimi auto-updates `docs/FeatureTracker.md` and `docs/trackers/*.md` after every task.
Local tracker updates happen FIRST — they survive session loss and are the primary source of truth.
Templates: `docs/templates/FeatureTracker.md` and `docs/templates/feature-tracker-detail.md`.

## Build & Report

After every task: build the project. Zero errors before moving on.

Use XcodeBuildMCP for builds:

**Session defaults** (workspace, scheme, simulator) are already pinned in `.xcodebuildmcp/config.yaml`. Check them once per session with `mcp__XcodeBuildMCP__session_show_defaults`; set them only if they're missing:
```
mcp__XcodeBuildMCP__session_set_defaults simulatorId: "BD630AD5-5A05-4663-8F1B-A17283EBCBF5" simulatorPlatform: "iOS Simulator"
```

**Then build/test:**
```
# Build
mcp__XcodeBuildMCP__build_sim

# Or build + run
mcp__XcodeBuildMCP__build_run_sim

# Test
mcp__XcodeBuildMCP__test_sim
```

**Why `simulatorId`:** device names are ambiguous across runtimes (e.g. `iPhone 17 Pro` exists on iOS 18.3, 26.0, and 26.2). The UDID pins one simulator (iPhone 16e, iOS 26.2) and eliminates flakiness.

**Package tests:** `sh scripts/run-tests.sh` (all packages) or `sh scripts/run-tests.sh Models Services`. It runs them on the iOS Simulator; don't use `swift test`, which builds for macOS.

**Fallback (Shell):**
```bash
# The pinned shared release (what CI builds; the workspace holds only the project):
xcodebuild -workspace SleepGuard.xcworkspace -scheme SleepGuard -destination 'platform=iOS Simulator,id=BD630AD5-5A05-4663-8F1B-A17283EBCBF5' build
# Against your local ../SleepGuardShared (unreleased changes): a throwaway workspace outside the repo
W=$TMPDIR/SleepGuardLocal.xcworkspace; mkdir -p $W
printf '<?xml version="1.0" encoding="UTF-8"?>\n<Workspace version = "1.0">\n<FileRef location = "absolute:%s/SleepGuard.xcodeproj"></FileRef>\n<FileRef location = "absolute:%s/../SleepGuardShared"></FileRef>\n</Workspace>\n' "$PWD" "$PWD" > $W/contents.xcworkspacedata
xcodebuild -workspace $W -scheme SleepGuard -destination 'platform=iOS Simulator,id=BD630AD5-5A05-4663-8F1B-A17283EBCBF5' build
```

## Session End Requirements

At the end of every coding session — even if mid-feature — you MUST produce detailed documentation. This is non-negotiable. The user reviews this to understand what was built and why.

Include:
- **Files changed:** [list every file touched]
- **What changed:** [one line per file]
- **Follow-up needed:** [anything requiring a decision]
- **Suggested branch**: `feature/[f#]/[t#]-short-description`
- **Suggested commit**: `[Task ID] — [Short description]` with bullet list of changes

> ⚠️ **Never omit Suggested branch and Suggested commit.** The user relies on these for git bookkeeping. This is part of the handoff.

### 1. Write a new session fragment in `docs/sessions/`

**Never append to a single shared file.** Create one new fragment file
`docs/sessions/[Date]-[short-slug].md` (e.g. `docs/sessions/2026-06-10-snore-filter.md`).
One session = one file. This is what keeps the log branch-proof: branches only
ever add files, so session logs can never merge-conflict.

**Do not write a session number.** Numbers are derived at compile time
(`python3 scripts/compile-sessions.py` continues numbering from the frozen
archive). The fragment only needs `date`, `feature`, `branch`, and `title` in
frontmatter. See `docs/sessions/README.md` for the full convention.

Use the fragment template in `docs/sessions/README.md` (sections: Completed, Technical Details,
Files Changed, Architecture Decisions, Build Status, Suggested Branch, Suggested Commit,
Changes done, Next Session, Open Questions). Read it before writing the fragment.

### 2. Create Feature Doc When Feature Ships

When ALL tasks in a feature are Done, create `docs/features/f[#]-[name].md` with:
- **Files table**: every file created/modified, with purpose
- **Routes table**: push and sheet destinations added
- **State table**: what state, where stored, scope
- **Edge cases**: how they're handled
- **Tasks Completed**: list all task IDs

See `docs/CODING_WORKFLOW.md` Phase 3 Step 4 for the full template.

### 3. Update Trackers

After every task (not just session end):
- `docs/trackers/f#-name.md` — check acceptance criteria, fill "Prompt Used" and "Notes"
- `docs/FeatureTracker.md` — dashboard counts, activity log, currently active, up next

### Why This Matters

The user cannot read your mind. They need to know:
- What code was written and where it lives
- Why architectural decisions were made
- What tradeoffs exist
- What's ready to test
- What comes next
- What decisions are blocked on them

**Never end a session with just "Done."** That's a conversation ender, not a handoff.

## These Guidelines Are Working If

- Diffs are small and traceable to the request.
- No rewrites due to overcomplication.
- Clarifying questions come before implementation, not after mistakes.
- Every view that loads asynchronously has a `ViewState` enum, not boolean flags.
- No feature imports another feature.
- Notion and FeatureTracker always agree.