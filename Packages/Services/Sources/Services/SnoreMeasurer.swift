public import Config
public import FactoryKit
import Foundation
public import Models
public import SleepAudioKit
public import SleepCore
import SleepLogging
import SleepStore
public import SwiftData

/// The live `SnoreMeasuring`: SleepGuardShared's `ClipSnores` reads each clip
/// off the main actor, and the results are saved in batches, so a run that is
/// cut short goes on where it stopped.
@MainActor
public final class SnoreMeasurer: SnoreMeasuring {
  public static let shared = SnoreMeasurer()

  private static let batchSize = 10

  private let preferences: any UserPreferencesStoring
  private let appConfig: any AppConfigProviding
  private let includesRhythm: Bool
  private let measure: @Sendable (ClipToMeasure) async -> ClipMeasurement?

  /// `includesRhythm`: the only finding that needs clips measured.
  /// `measure`: reads a clip; `nil` when cancelled. One whose file is gone is
  /// unreadable, which isn't stored.
  public init(
    preferences: any UserPreferencesStoring = Container.shared.userPreferences(),
    appConfig: any AppConfigProviding = Container.shared.appConfig(),
    includesRhythm: Bool = SnoringPatterns.includesRhythm,
    measure: @escaping @Sendable (ClipToMeasure) async -> ClipMeasurement? = { clip in
      guard let url = AudioFileURLResolver.resolve(clip.fileName) else { return .unreadable }
      return await ClipSnores().measure(url, eventDuration: clip.eventDuration)
    })
  {
    self.preferences = preferences
    self.appConfig = appConfig
    self.includesRhythm = includesRhythm
    self.measure = measure
  }

  private var isOn: Bool {
    includesRhythm && appConfig.isEnabled(.snoringPatterns) && preferences.snoringPatternsEnabled
  }

  public func measureNewClips(in context: ModelContext) async {
    guard isOn else { return }
    do {
      var batch: [UUID: ClipMeasurement] = [:]
      for clip in try SleepStore.clipsToMeasure(since: SnoringPatterns.windowStart(now: .now), in: context) {
        let measurement = await measure(clip)
        // Turned off while the clip was read: keep nothing of this batch.
        guard isOn else { return }
        guard let measurement else { break }
        batch[clip.eventID] = measurement
        if batch.count == Self.batchSize {
          try save(batch, in: context)
          batch = [:]
        }
      }
      if !batch.isEmpty { try save(batch, in: context) }
    } catch {
      Log.storage.error("Measuring clips failed: \(String(describing: error), privacy: .public)")
    }
  }

  public func removeMeasurements(in context: ModelContext) {
    do {
      try SleepStore.removeMeasurements(in: context)
      try context.save()
    } catch {
      Log.storage.error("Removing clip measurements failed: \(String(describing: error), privacy: .public)")
    }
  }

  private func save(_ batch: [UUID: ClipMeasurement], in context: ModelContext) throws {
    try SleepStore.store(batch, in: context)
    try context.save()
  }
}
