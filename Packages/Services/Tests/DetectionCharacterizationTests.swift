import Config
import ConfigTestSupport
import Foundation
import Models
import Observation
import ServicesTestSupport
import SleepCore
import SleepStore
import Testing
@testable import AudioEngine
@testable import Services

/// End-to-end behavior of `RealtimeDetectionTracker` on scripted 50 ms samples:
/// the events, bursts, gaps and melody calls a session ends up with. Written
/// against the tracker before `DetectionStateMachine` was extracted (F22-T8), so
/// the extraction has to reproduce every line.
///
/// Since F22-T10 the rules run on `DetectionEngine`'s actor. The harness waits
/// for the engine after every sample, as the real 50 ms spacing does. The
/// controller's own 50 ms loop is off, so only scripted samples arrive.
@MainActor
struct DetectionCharacterizationTests {
  // MARK: - Sampling and interruptions (F27-T8)

  /// The tap delivers ~43–47 buffers a second depending on the route; the
  /// decimator turns either into the same 20 Hz samples.
  @Test func snoringThroughTheTapGivesTheSameNightAtEitherBufferRate() async throws {
    var summaries: [[String]] = []
    for hz in [43.0, 47.0] {
      let harness = try DetectionHarness()
      await harness.snoreThroughTap(1, hz: hz, db: -60, confidence: 0)
      await harness.snoreThroughTap(3, hz: hz, db: -35, confidence: 0.6)
      await harness.snoreThroughTap(11, hz: hz, db: -60, confidence: 0)
      summaries.append(harness.summary())
    }
    #expect(summaries[0].count == 2) // one event + the melody line
    #expect(summaries[0] == summaries[1])
  }

  /// Sleep Apnea Signs never changes snoring: the same night with breathing
  /// measured and pause clips saved gives the same events, clips and melody
  /// calls (F30).
  @Test func measuringBreathingLeavesSnoringUnchanged() async throws {
    var summaries: [[String]] = []
    for measuresBreathing in [false, true] {
      let harness = try DetectionHarness(measuresBreathing: measuresBreathing)
      // A breath every 4 s in a room at about -75 dB, a 25-second quiet,
      // breathing again, then snoring (the levels `BreathingPauseFinderTests` uses).
      func room(_ seconds: Double) async {
        for half in 0..<Int(seconds * 2) {
          await harness.snoreThroughTap(0.5, hz: 43, db: -60, confidence: 0, breathingDB: half.isMultiple(of: 2) ? -75.8 : -74.2)
        }
      }
      func breathe(for seconds: Double) async {
        for _ in 0..<Int(seconds / 4) {
          await harness.snoreThroughTap(1.5, hz: 43, db: -60, confidence: 0, breathingDB: -55)
          await room(2.5)
        }
      }
      await breathe(for: 180)
      await room(25)
      await breathe(for: 40)
      await harness.snoreThroughTap(3, hz: 43, db: -35, confidence: 0.6, breathingDB: -55)
      await room(11)
      #expect(harness.recorder.measuresBreathing == measuresBreathing)
      // With breathing measured, the 20-second quiet was saved as a pause clip.
      #expect(harness.recorder.pauseClipRequests.isEmpty == !measuresBreathing)
      summaries.append(harness.summary() + harness.events.map { $0.clipFileName ?? "no clip" })
    }
    #expect(summaries[0].count >= 2)
    #expect(summaries[0] == summaries[1])
  }

  @Test func aCallEndsTheOpenEventAndBecomesAnInterruptionGap() async throws {
    let harness = try DetectionHarness()
    await harness.silence(1)
    await harness.snore(3, db: -35, confidence: 0.6)
    await harness.interruptCapture(for: 30)
    await harness.silence(1)

    #expect(harness.events.count == 1)
    let gap = try #require(harness.gaps.last)
    #expect(gap.kind == .interruption)
    #expect(abs(gap.duration - 30) < 0.001)
    #expect(!gap.snoringResumed)
  }

  // MARK: - Snore events

  @Test func sustainedSnoringBecomesOneEvent() async throws {
    let harness = try DetectionHarness()
    await harness.silence(1)
    await harness.snore(3, db: -35, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.summary() == [
      "snoring light t=1.05 d=2.95 avg=-35.0 peak=-35.0 conf=0.60 bursts=[0.00-3.00]",
      "melody requests=58 stops=0",
    ])
  }

  @Test func twoSnoringSamplesAreIgnored() async throws {
    let harness = try DetectionHarness()
    await harness.snore(0.1, db: -35, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.summary() == ["melody requests=0 stops=0"])
  }

  @Test(arguments: [
    (UserPreferences.DetectionSensitivity.medium, false),
    (.high, true),
  ])
  func minimumDurationDependsOnSensitivity(sensitivity: UserPreferences.DetectionSensitivity, kept: Bool) async throws {
    let harness = try DetectionHarness(sensitivity: sensitivity)
    await harness.snore(0.8, db: -35, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.events.count == (kept ? 1 : 0))
  }

  @Test(arguments: [(Float(0.4), false), (0.6, true)])
  func shortEventsNeedHighConfidence(confidence: Float, kept: Bool) async throws {
    let harness = try DetectionHarness()
    await harness.snore(2, db: -35, confidence: confidence)
    await harness.silence(11)
    #expect(harness.events.count == (kept ? 1 : 0))
  }

  @Test func briefPauseSplitsBurstsButNotTheEvent() async throws {
    let harness = try DetectionHarness()
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(2)
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.summary() == [
      "snoring light t=0.05 d=5.95 avg=-35.0 peak=-35.0 conf=0.60 bursts=[0.00-2.00, 4.10-6.00]",
      "melody requests=76 stops=0",
    ])
  }

  @Test func intensityKeepsTheLoudestTier() async throws {
    let harness = try DetectionHarness()
    await harness.snore(1.5, db: -35, confidence: 0.6)
    await harness.snore(1.5, db: -15, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.summary() == [
      "snoring loud t=0.05 d=2.95 avg=-24.7 peak=-15.0 conf=0.60 bursts=[0.00-3.00]",
      "melody requests=58 stops=0",
    ])
  }

  @Test func sessionEndFinalizesTheOpenEvent() async throws {
    let harness = try DetectionHarness()
    await harness.snore(4, db: -35, confidence: 0.6)
    await harness.tracker.finishDetection()
    #expect(harness.summary() == [
      "snoring light t=0.05 d=3.95 avg=-35.0 peak=-35.0 conf=0.60 bursts=[0.00-3.95]",
      "melody requests=78 stops=0",
    ])
  }

  // MARK: - Snore Interrupter

  /// The melody pauses the mic; snoring resumes within the 3 s breathing delay,
  /// so the first gap counts as snoring and the event spans it. Resumed snoring
  /// re-triggers the melody; after the second gap nothing resumes, so the event
  /// ends at the last snoring sample before it.
  @Test func melodyGapWithResumedSnoringExtendsTheEvent() async throws {
    let harness = try DetectionHarness(melody: .pausesMic)
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(5)
    harness.interrupter.stop()
    await harness.silence(1)
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(3)
    harness.interrupter.stop()
    await harness.silence(11)
    #expect(harness.summary() == [
      "snoring light t=0.05 d=8.10 avg=-35.0 peak=-35.0 conf=0.60 bursts=[0.00-0.10, 8.10-8.10]",
      "gap t=0.15 d=6.85 resumed=true",
      "gap t=8.15 d=4.85 resumed=false",
      "melody requests=2 stops=2",
    ])
  }

  /// No snoring within the breathing delay: the event is cut back to where
  /// snoring was before the melody, and the gap doesn't count. The melody starts
  /// on the onset sample, so that span is 0.10 s, under every minimum duration:
  /// the event is discarded and only the gap remains. (Pinned, not endorsed.)
  @Test func melodyGapWithoutSnoringDiscardsTheEvent() async throws {
    let harness = try DetectionHarness(melody: .pausesMic)
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(5)
    harness.interrupter.stop()
    await harness.silence(11)
    #expect(harness.summary() == [
      "gap t=0.15 d=6.85 resumed=false",
      "melody requests=1 stops=1",
    ])
  }

  /// With the mic still live, sustained silence stops the melody, but only
  /// after its 4 s minimum play time.
  @Test func sustainedSilenceStopsTheMelodyAfterItsMinimumPlayTime() async throws {
    let harness = try DetectionHarness(melody: .keepsMicLive)
    await harness.snore(1, db: -35, confidence: 0.6)
    await harness.silence(6)
    #expect(harness.summary() == [
      "gap t=0.15 d=4.00 resumed=false",
      "melody requests=16 stops=1",
    ])
  }

  // MARK: - Sleep talking

  @Test func speechBecomesASleepTalkingEvent() async throws {
    let harness = try DetectionHarness(sleepTalking: true)
    await harness.speech(2, db: -40, confidence: 0.8)
    await harness.silence(11)
    #expect(harness.summary() == [
      "sleepTalking quiet t=0.05 d=1.95 avg=-40.0 peak=-40.0 conf=0.00 bursts=[]",
      "melody requests=0 stops=0",
    ])
  }

  @Test func snoringEndsTheSpeechEventImmediately() async throws {
    let harness = try DetectionHarness(sleepTalking: true)
    await harness.speech(2, db: -40, confidence: 0.8)
    await harness.snore(2, db: -35, confidence: 0.6)
    await harness.silence(11)
    #expect(harness.summary() == [
      "sleepTalking quiet t=0.05 d=2.00 avg=-40.0 peak=-40.0 conf=0.00 bursts=[]",
      "snoring light t=2.05 d=1.95 avg=-35.0 peak=-35.0 conf=0.60 bursts=[0.00-2.00]",
      "melody requests=38 stops=0",
    ])
  }

  @Test func speechIsIgnoredWhenSleepTalkingIsOff() async throws {
    let harness = try DetectionHarness(sleepTalking: false)
    await harness.speech(2, db: -40, confidence: 0.8)
    await harness.silence(11)
    #expect(harness.summary() == ["melody requests=0 stops=0"])
  }
}

// MARK: - Harness

/// Settable time for the tracker's clock.
@MainActor
final class ScriptedClock {
  var now: Date
  init(_ now: Date) {
    self.now = now
  }
}

/// Behaves like `SnoreInterrupterPlayer` where the tracker can tell: `stop()`
/// posts `.snoreInterrupterDidStop` synchronously, and starting can pause the
/// mic (the real `AudioRecorder` does on `.snoreInterrupterWillPlay`).
@MainActor
@Observable
final class ScriptedInterrupter: SnoreInterrupterPlaying {
  enum Melody { case never, pausesMic, keepsMicLive }

  var isPlaying = false
  var currentMelody: SleepCore.Melody?
  var isMutedForSession = false
  private(set) var requests = 0
  private(set) var stops = 0
  private let melody: Melody
  private let recorder: FakeAudioRecorder

  init(melody: Melody, recorder: FakeAudioRecorder) {
    self.melody = melody
    self.recorder = recorder
  }

  func playIfNeeded() {
    requests += 1
    guard melody != .never, !isPlaying else { return }
    isPlaying = true
    if melody == .pausesMic { recorder.isPaused = true }
  }

  func stop() {
    let wasPlaying = isPlaying
    isPlaying = false
    if wasPlaying {
      stops += 1
      recorder.isPaused = false
    }
    NotificationCenter.default.post(name: .snoreInterrupterDidStop, object: self)
  }

  func muteForSession() { isMutedForSession = true }
  func resetSessionMute() { isMutedForSession = false }
}

@MainActor
final class DetectionHarness {
  let recorder = FakeAudioRecorder()
  let interrupter: ScriptedInterrupter
  let tracker: RealtimeDetectionTracker
  private let controller: SessionRecordingController
  private let clock: ScriptedClock
  private let start: Date
  private var tick = 0
  private lazy var tapStart = start

  /// `measuresBreathing`: Sleep Apnea Signs on (the flag and the check), so
  /// breathing is measured and pause clips are saved alongside.
  init(
    sensitivity: UserPreferences.DetectionSensitivity = .medium,
    sleepTalking: Bool = false,
    melody: ScriptedInterrupter.Melody = .never,
    measuresBreathing: Bool = false) throws
  {
    let preferences = UserPreferences.isolated()
    preferences.detectionSensitivity = sensitivity
    preferences.detectSleepTalking = sleepTalking
    preferences.apneaSignsEnabled = measuresBreathing
    let appConfig = AppConfig.isolated()
    appConfig.apply(flags: [FeatureFlag.apneaSigns.rawValue: measuresBreathing], tabs: [], learnTab: nil, updateGate: .none)
    let interrupter = ScriptedInterrupter(melody: melody, recorder: recorder)
    let pending = FakePendingSessionStore()
    let checkpoints = FakeSessionCheckpointStore()
    let rawLog = FakeSessionRawLogWriter()
    let clock = ScriptedClock(Date())
    controller = SessionRecordingController(
      audioRecorder: recorder,
      snoreInterrupterPlayer: interrupter,
      preferences: preferences,
      pendingSessionStore: pending,
      checkpointStore: checkpoints,
      rawLogWriter: rawLog,
      appConfig: appConfig,
      runsProcessingLoop: false)
    tracker = RealtimeDetectionTracker(
      audioRecorder: recorder,
      snoreInterrupterPlayer: interrupter,
      preferences: preferences,
      pendingSessionStore: pending,
      checkpointStore: checkpoints,
      rawLogWriter: rawLog,
      clock: { clock.now })
    tracker.recording = controller
    controller.attach(detection: tracker)
    try controller.startSession()
    start = try #require(controller.currentSession).start
    clock.now = start
    self.clock = clock
    self.interrupter = interrupter
  }

  isolated deinit {
    controller.stopAndDiscardSession()
  }

  var events: [NightEventRecord] {
    (controller.currentSession?.events ?? []).sorted { $0.start < $1.start }
  }

  func snore(_ seconds: Double, db: Float, confidence: Float) async {
    await feed(seconds, db: db, snoreConfidence: confidence, speechConfidence: 0)
  }

  func speech(_ seconds: Double, db: Float, confidence: Float) async {
    await feed(seconds, db: db, snoreConfidence: 0, speechConfidence: confidence)
  }

  func silence(_ seconds: Double) async {
    await feed(seconds, db: -60, snoreConfidence: 0, speechConfidence: 0)
  }

  /// One sample per 50 ms, timestamped from an integer tick so times don't drift.
  private func feed(_ seconds: Double, db: Float, snoreConfidence: Float, speechConfidence: Float) async {
    for _ in 0..<Int((seconds / 0.05).rounded()) {
      tick += 1
      clock.now = start.addingTimeInterval(Double(tick) * 0.05)
      tracker.processAudioLevel(
        db: db, peakDB: nil, spectralScore: 0, snoreConfidence: snoreConfidence, speechConfidence: speechConfidence)
      await tracker.waitUntilProcessed()
    }
  }

  var gaps: [RecordingGap] {
    controller.currentSession?.recordingGaps ?? []
  }

  /// Readings the way the app delivers them: one per tapped buffer at `hz`,
  /// through the recorder's callback, decimated by the controller to 20 Hz.
  func snoreThroughTap(_ seconds: Double, hz: Double, db: Float, confidence: Float, breathingDB: Double? = nil) async {
    recorder.breathingDB = breathingDB
    recorder.currentDB = db
    recorder.currentPeakDB = db
    recorder.snoreConfidence = confidence
    for index in 1...Int((seconds * hz).rounded()) {
      clock.now = tapStart.addingTimeInterval(Double(index) / hz)
      recorder.onLevels?(clock.now)
      await tracker.waitUntilProcessed()
    }
    tapStart = clock.now
  }

  /// A call takes the microphone for `seconds`.
  func interruptCapture(for seconds: Double) async {
    recorder.onCaptureInterruption?(true, clock.now)
    tick += Int((seconds / 0.05).rounded())
    clock.now = start.addingTimeInterval(Double(tick) * 0.05)
    tapStart = clock.now
    recorder.onCaptureInterruption?(false, clock.now)
    await tracker.waitUntilProcessed()
  }

  func summary() -> [String] {
    let session = controller.currentSession
    let eventLines = events.map { event in
      let bursts = (event.bursts).map { "\(f($0.startOffset))-\(f($0.endOffset))" }.joined(separator: ", ")
      return "\(event.category.rawValue) \(event.intensity.rawValue) t=\(f(event.start.timeIntervalSince(start))) "
        + "d=\(f(event.duration)) avg=\(f(event.averageDB, 1)) peak=\(f(event.peakDB, 1)) "
        + "conf=\(f(event.averageConfidence)) bursts=[\(bursts)]"
    }
    let gapLines = (session?.recordingGaps ?? []).map {
      "gap t=\(f($0.startOffset)) d=\(f($0.duration)) resumed=\($0.snoringResumed)"
    }
    return eventLines + gapLines + ["melody requests=\(interrupter.requests) stops=\(interrupter.stops)"]
  }

  private func f(_ value: Double, _ digits: Int = 2) -> String {
    String(format: "%.\(digits)f", value)
  }
}
