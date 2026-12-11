import Config
import ConfigTestSupport
import Foundation
import Models
import PlatformTestSupport
import ServicesTestSupport
import SleepCore
import SleepStore
import Testing
@testable import Services

/// Sleep Apnea Signs: with the remote flag and the check on, recording
/// measures breathing and the saved night carries what was heard; with
/// either off, nothing is measured.
@MainActor
struct BreathingRecordingTests {
  private func controller(
    checkOn: Bool, flagOn: Bool = true, requiresPro: Bool = false, hasPro: Bool = false,
    config: AppConfig = .isolated()) -> (SessionRecordingController, FakeAudioRecorder)
  {
    config.apply(
      flags: [FeatureFlag.apneaSigns.rawValue: flagOn, FeatureFlag.apneaSignsRequiresPro.rawValue: requiresPro],
      tabs: [], learnTab: nil, updateGate: .none)
    let preferences = UserPreferences.isolated()
    preferences.apneaSignsEnabled = checkOn
    let recorder = FakeAudioRecorder()
    let controller = SessionRecordingController(
      audioRecorder: recorder,
      snoreInterrupterPlayer: FakeSnoreInterrupterPlayer(),
      preferences: preferences,
      pendingSessionStore: FakePendingSessionStore(),
      checkpointStore: FakeSessionCheckpointStore(),
      rawLogWriter: FakeSessionRawLogWriter(),
      appConfig: config,
      proAccess: FakeProAccess(hasPro: hasPro),
      runsProcessingLoop: false)
    return (controller, recorder)
  }

  @Test func theNightCarriesItsBreathingWhenTheCheckIsOn() async throws {
    let (controller, recorder) = controller(checkOn: true)
    try controller.startSession()
    #expect(recorder.measuresBreathing)
    let start = try #require(controller.currentSession?.start)
    for step in 0..<40 {
      recorder.breathingDB = -60
      recorder.onLevels?(start.addingTimeInterval(Double(step) * 0.05))
    }

    let night = await controller.stopSession()

    #expect(night?.breathing?.version == BreathingPauseFinder.version)
  }

  @Test func theFlagIsOffByDefault() {
    #expect(!AppConfig.isolated().isEnabled(.apneaSigns))
  }

  @Test(arguments: [(false, true), (true, false), (false, false)])
  func nothingIsMeasuredUnlessTheFlagAndTheCheckAreOn(flagOn: Bool, checkOn: Bool) async throws {
    let (controller, recorder) = controller(checkOn: checkOn, flagOn: flagOn)
    try controller.startSession()
    #expect(!recorder.measuresBreathing)

    let night = await controller.stopSession()

    #expect(night?.breathingData == nil)
  }

  /// Made Pro: someone without it is locked and isn't listened to; with it,
  /// as before.
  @Test(arguments: [false, true]) func whenProIsRequiredOnlyProIsMeasured(hasPro: Bool) async throws {
    let (controller, recorder) = controller(checkOn: true, requiresPro: true, hasPro: hasPro)
    try controller.startSession()
    #expect(recorder.measuresBreathing == hasPro)

    let night = await controller.stopSession()

    #expect((night?.breathingData != nil) == hasPro)
  }

  /// Turning the flag off during a night changes the next night, not this one.
  @Test func aFlagTurnedOffMidNightKeepsThisNightMeasured() async throws {
    let config = AppConfig.isolated()
    let (controller, recorder) = controller(checkOn: true, config: config)
    try controller.startSession()
    config.apply(flags: [FeatureFlag.apneaSigns.rawValue: false], tabs: [], learnTab: nil, updateGate: .none)

    let night = await controller.stopSession()

    #expect(recorder.measuresBreathing)
    #expect(night?.breathing != nil)
    #expect(!config.isEnabled(.apneaSigns))
  }
}
