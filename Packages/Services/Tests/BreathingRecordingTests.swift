import Config
import ConfigTestSupport
import Foundation
import PlatformTestSupport
import ServicesTestSupport
import SleepCore
import SleepStore
import Testing
@testable import Services

/// Sleep Apnea Signs: with the check on, recording measures breathing and the
/// saved night carries what was heard; with it off, nothing is measured.
@MainActor
struct BreathingRecordingTests {
  private func controller(checkOn: Bool) -> (SessionRecordingController, FakeAudioRecorder) {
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
      appConfig: AppConfig.isolated(),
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

  @Test func nothingIsMeasuredWhenTheCheckIsOff() async throws {
    let (controller, recorder) = controller(checkOn: false)
    try controller.startSession()
    #expect(!recorder.measuresBreathing)

    let night = await controller.stopSession()

    #expect(night?.breathingData == nil)
  }
}
