public import Config
public import FactoryKit
import Foundation
import Models
import SleepCore
import SleepLogging
import SleepStore
public import SwiftData

/// The live `PauseClipCleaning`: SleepGuardShared's `PauseClips` decides,
/// on the report from the phone's own nights (ADR 0013).
@MainActor
public final class PauseClipCleanup: PauseClipCleaning {
  public static let shared = PauseClipCleanup()

  private let preferences: any UserPreferencesStoring
  private let appConfig: any AppConfigProviding

  public init(
    preferences: any UserPreferencesStoring = Container.shared.userPreferences(),
    appConfig: any AppConfigProviding = Container.shared.appConfig())
  {
    self.preferences = preferences
    self.appConfig = appConfig
  }

  public func prune(in context: ModelContext) {
    let isOn = appConfig.isEnabled(.apneaSigns) && preferences.apneaSignsEnabled
    remove(in: context) { records in
      guard isOn else { return Set(records.flatMap { $0.breathing?.clips ?? [] }.map(\.fileName)) }
      let now = Date()
      let measured = try context.fetch(FetchDescriptor<NightRecord>(predicate: #Predicate { $0.breathingData != nil }))
      let outcome = ApneaSigns.make(from: measured.map(\.night), apple: .none, now: now).outcome
      return Set(PauseClips.expired(in: records.map(\.night), outcome: outcome, now: now))
    }
  }

  public func removeAll(in context: ModelContext) {
    remove(in: context) { records in Set(records.flatMap { $0.breathing?.clips ?? [] }.map(\.fileName)) }
  }

  /// Deletes the clips `names` picks among the nights that have some, and
  /// takes them off those nights.
  private func remove(in context: ModelContext, names: ([NightRecord]) throws -> Set<String>) {
    do {
      let records = try context.fetch(FetchDescriptor<NightRecord>(predicate: #Predicate { $0.breathingData != nil }))
        .filter { $0.breathing?.clips?.isEmpty == false }
      let removed = try names(records)
      guard !removed.isEmpty else { return }
      for record in records {
        guard var breathing = record.breathing, let clips = breathing.clips else { continue }
        let gone = clips.filter { removed.contains($0.fileName) }
        guard !gone.isEmpty else { continue }
        removeFiles(pauseClipURLs(gone))
        let kept = clips.filter { !removed.contains($0.fileName) }
        breathing.clips = kept.isEmpty ? nil : kept
        record.breathing = breathing
        record.refreshSummary(using: appConfig.sleepScoreConfig)
      }
      try context.save()
      Log.storage.info("Removed \(removed.count) pause clip(s)")
    } catch {
      Log.storage.error("Removing pause clips failed: \(String(describing: error), privacy: .public)")
    }
  }
}
