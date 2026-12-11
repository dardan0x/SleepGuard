import Config
import FactoryKit
import Health
import Services
import SleepCore
import SleepGuardContentKit
import SleepLogging
import SleepStore
import SwiftData
public import SwiftUI
import UIKit

/// The Sleep Apnea Signs sheet (remote flag `apneaSigns`): loads the Breathing report and
/// Snoring Patterns (only with its own flag on), and turns each on and off. The shared
/// `SleepApneaSignsContent` draws every state (ADR 0006, ADR 0013).
///
/// Apple Watch data (Breathing Disturbances, Apple's notifications, and
/// sleep stages for nights that have none) is read when the sheet opens and
/// never stored. The pause clips kept from nights with many pauses are listed
/// under the report (F30); turning the check off deletes them. Locked (needs
/// Pro they don't have, F31): read-only and blurred, without Apple Watch data.
@MainActor
public struct ApneaSignsView: View {
  @Injected(\.appConfig) private var appConfig
  @Injected(\.proAccess) private var proAccess
  @Injected(\.userPreferences) private var userPreferences
  @Injected(\.snoreMeasurer) private var snoreMeasurer
  @Injected(\.healthKitSync) private var healthKitSync
  @Injected(\.pauseClipCleanup) private var pauseClipCleanup
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  @State private var breathing: ApneaSignsState = .loading
  @State private var snoring: SnoringPatternsState = .loading
  @State private var clips: [ApneaPauseClip] = []
  @State private var player = PauseClipPlayer()

  public init() {}

  public var body: some View {
    SleepApneaSignsContent(
      segment: segment, breathing: breathing,
      snoring: appConfig.isEnabled(.snoringPatterns) ? snoring : nil, usesAppleWatch: usesAppleWatch,
      actions: ApneaSignsActions(
        turnOn: { userPreferences.apneaSignsEnabled = true },
        turnOff: turnOff,
        retry: { Task { await loadBreathing() } },
        share: share,
        close: { dismiss() },
        snoringTurnOn: { userPreferences.snoringPatternsEnabled = true },
        snoringTurnOff: turnOffSnoring,
        snoringRetry: { snoring = SnoringPatternsView.reportState(in: modelContext) },
        playClip: { player.toggle($0) }),
      pauseClips: clips, playingClip: player.playing, lock: lock)
      .task(id: [userPreferences.apneaSignsEnabled, userPreferences.apneaSignsUsesAppleWatch]) { await loadBreathing() }
      .task(id: userPreferences.snoringPatternsEnabled) { await loadSnoring() }
      .onDisappear { player.stop() }
  }

  /// This version can't sell Pro: it asks for an update.
  private var lock: ApneaSignsLock? {
    ApneaSignsAccess(config: appConfig, pro: proAccess) == .locked ? .updateRequired : nil
  }

  private var segment: Binding<ApneaSignsSegment> {
    Binding(
      get: { userPreferences.apneaSignsShowsSnoring ? .snoring : .breathing },
      set: { userPreferences.apneaSignsShowsSnoring = $0 == .snoring })
  }

  /// Turning it on asks Health for the breathing data.
  private var usesAppleWatch: Binding<Bool> {
    Binding(
      get: { userPreferences.apneaSignsUsesAppleWatch },
      set: { isOn in
        userPreferences.apneaSignsUsesAppleWatch = isOn
        if isOn { Task { await healthKitSync.requestBreathingAuthorization() } }
      })
  }

  private func loadBreathing() async {
    guard userPreferences.apneaSignsEnabled else {
      withAnimation { breathing = .off }
      return
    }
    let now = Date.now
    let since = ApneaSigns.windowStart(now: now)
    do {
      let records = try modelContext.fetch(
        FetchDescriptor<NightRecord>(predicate: #Predicate { $0.start >= since }, sortBy: [SortDescriptor(\.start)]))
        .filter { $0.breathingData != nil }
      let report = await ApneaSigns.report(
        on: records.map(\.night), usesAppleWatch: userPreferences.apneaSignsUsesAppleWatch && lock == nil, now: now,
        stages: { night in
          guard let record = records.first(where: { $0.id == night.id }) else { return [] }
          return await healthKitSync.fetchSleepStages(for: record)
        },
        apple: { from, to in await healthKitSync.breathingData(from: from, to: to) })
      guard !Task.isCancelled else { return }
      clips = Self.pauseClips(of: records)
      withAnimation { breathing = .loaded(report) }
    } catch {
      guard !Task.isCancelled else { return }
      Log.storage.error("Loading Sleep Apnea Signs failed: \(error.localizedDescription, privacy: .public)")
      withAnimation { breathing = .failed }
    }
  }

  /// The same as the Snoring Patterns sheet: what is stored, then again once
  /// new clips are measured.
  private func loadSnoring() async {
    guard userPreferences.snoringPatternsEnabled else {
      withAnimation { snoring = .off }
      return
    }
    snoring = SnoringPatternsView.reportState(in: modelContext)
    await snoreMeasurer.measureNewClips(in: modelContext)
    guard !Task.isCancelled else { return }
    let state = SnoringPatternsView.reportState(in: modelContext)
    withAnimation { snoring = state }
  }

  /// The newest kept pause clips, newest night first: a few to listen to,
  /// not every night's.
  private static func pauseClips(of records: [NightRecord]) -> [ApneaPauseClip] {
    Array(records.reversed().lazy.flatMap { record in
      (record.breathing?.clips ?? []).map {
        ApneaPauseClip(id: $0.fileName, start: record.start.addingTimeInterval($0.pause.start), duration: $0.pause.duration)
      }
    }.prefix(6))
  }

  /// Turning the check off deletes the pause clips (ADR 0013).
  private func turnOff() {
    userPreferences.apneaSignsEnabled = false
    player.stop()
    clips = []
    pauseClipCleanup.removeAll(in: modelContext)
  }

  private func turnOffSnoring() {
    userPreferences.snoringPatternsEnabled = false
    snoreMeasurer.removeMeasurements(in: modelContext)
  }

  /// The one-page PDF for a doctor, through the share sheet.
  private func share() {
    guard lock == nil, case let .loaded(report) = breathing else { return }
    do {
      let url = try ApneaSignsPDF.write(
        report, appName: Self.appName, date: .now, to: FileManager.default.temporaryDirectory)
      guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            var top = scene.keyWindow?.rootViewController else { return }
      while let presented = top.presentedViewController {
        top = presented
      }
      top.present(UIActivityViewController(activityItems: [url], applicationActivities: nil), animated: true)
    } catch {
      Log.storage.error("Sleep Apnea Signs PDF failed: \(error.localizedDescription, privacy: .public)")
    }
  }

  private static var appName: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
      ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "SleepGuard"
  }
}
