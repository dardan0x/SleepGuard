import Config
import ConfigTestSupport
import Foundation
import Models
import ModelsTestSupport
import SleepCore
import SleepStore
import SwiftData
import Testing
@testable import Services

/// Which clips get measured, and when nothing is. The snores themselves are
/// tested in SleepGuardShared.
@MainActor
struct SnoreMeasurerTests {
  private let store: TestStore
  private let preferences = UserPreferences.isolated()
  private let appConfig = AppConfig.isolated()

  init() throws {
    store = try TestStore()
    preferences.snoringPatternsEnabled = true
    setFlag(true)
  }

  private func setFlag(_ isOn: Bool) {
    appConfig.apply(flags: [FeatureFlag.snoringPatterns.rawValue: isOn], tabs: [], learnTab: nil, updateGate: .none)
  }

  private func measurer(
    includesRhythm: Bool = true,
    measure: @escaping @Sendable (ClipToMeasure) async -> ClipMeasurement? = { clip in
      ClipMeasurement(quality: .good, measuredDuration: clip.eventDuration, intervals: [4])
    }) -> SnoreMeasurer
  {
    SnoreMeasurer(preferences: preferences, appConfig: appConfig, includesRhythm: includesRhythm, measure: measure)
  }

  /// Last night, with this many clips. Their files don't exist.
  private func insertClips(_ count: Int) throws {
    let start = Date.now.addingTimeInterval(-10 * 3600)
    let events = (0..<count).map { index in
      let event = NightEventRecord.fixture(at: start.addingTimeInterval(Double(index) * 600))
      event.clipFileName = "measurer-test-\(index).m4a"
      return event
    }
    try store.insert(.fixture(start: start), events: events)
  }

  private func measuredCount() throws -> Int {
    try SleepStore.measuredNights(since: .distantPast, in: store.context).reduce(0) { $0 + $1.measurements.count }
  }

  @Test func everyClipIsMeasuredOnceAndSaved() async throws {
    try insertClips(12) // more than a batch
    await measurer().measureNewClips(in: store.context)
    #expect(try measuredCount() == 12)
    #expect(!store.context.hasChanges)

    await measurer { _ in
      Issue.record("Measured twice")
      return nil
    }.measureNewClips(in: store.context)
  }

  @Test(arguments: [(false, true, true), (true, false, true), (true, true, false)])
  func nothingIsReadWhileAnyOfTheThreeIsOff(flag: Bool, preference: Bool, rhythm: Bool) async throws {
    setFlag(flag)
    preferences.snoringPatternsEnabled = preference
    try insertClips(1)
    await measurer(includesRhythm: rhythm) { _ in
      Issue.record("Read a clip")
      return nil
    }.measureNewClips(in: store.context)
    #expect(try measuredCount() == 0)
  }

  @Test func turningItOffStopsAndKeepsNothingOfTheBatch() async throws {
    try insertClips(3)
    await measurer { [preferences] _ in
      await MainActor.run { preferences.snoringPatternsEnabled = false }
      return ClipMeasurement(quality: .good, measuredDuration: 60, intervals: [4])
    }.measureNewClips(in: store.context)
    #expect(try measuredCount() == 0)
  }

  /// The live reader, on a clip whose file is gone.
  @Test func aMissingFileLeavesTheClipUnmeasured() async throws {
    try insertClips(1)
    await SnoreMeasurer(preferences: preferences, appConfig: appConfig, includesRhythm: true).measureNewClips(in: store.context)
    #expect(try measuredCount() == 0)
  }

  @Test func removingForgetsEveryMeasurement() async throws {
    try insertClips(2)
    await measurer().measureNewClips(in: store.context)
    measurer().removeMeasurements(in: store.context)
    #expect(try measuredCount() == 0)
    #expect(!store.context.hasChanges)
  }

  @Test func theFeatureAndItsSwitchStartOff() {
    #expect(!AppConfig.isolated().isEnabled(.snoringPatterns))
    #expect(AppConfig.isolated().isEnabled(.trends))
    #expect(!UserPreferences.isolated().snoringPatternsEnabled)
  }
}
