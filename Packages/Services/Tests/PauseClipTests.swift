import Config
import ConfigTestSupport
import Foundation
import HealthTestSupport
import Models
import ModelsTestSupport
import ServicesTestSupport
import SleepCore
import SleepStore
import SwiftData
import Testing
@testable import Services

/// Pause clips (Sleep Apnea Signs, F30): saved while a night records, kept
/// only from a night at the sign level, and deleted when no longer needed.
/// Nights made up from numbers; none stands for a medical case.
@MainActor
@Suite(.serialized)
struct PauseClipTests {
  private let nightStart = Date(timeIntervalSinceReferenceDate: 800_000_000)

  private func span(_ start: TimeInterval, lasting duration: TimeInterval) -> NightBreathing.Span {
    .init(start: start, end: start + duration)
  }

  /// A clip whose file exists in the clips folder.
  private func clip(_ start: TimeInterval, lasting duration: TimeInterval) throws -> PauseClip {
    let name = PauseClips.fileName(id: UUID())
    try Data([0]).write(to: AudioFileURLResolver.url(for: name))
    return PauseClip(pause: span(start, lasting: duration), fileName: name)
  }

  private func exists(_ clip: PauseClip) -> Bool {
    AudioFileURLResolver.resolve(clip.fileName) != nil
  }

  /// Breathing heard for four hours with `pauses` 20-second pauses.
  private func breathing(pauses: Int, clips: [PauseClip]) -> NightBreathing {
    let step = 4 * 3600 / Double(max(pauses, 1))
    return NightBreathing(
      version: BreathingPauseFinder.version, heard: [span(0, lasting: 4 * 3600)],
      pauses: (0..<pauses).map { span(Double($0) * step + 1, lasting: 20) }, clips: clips)
  }

  // MARK: - While recording

  @Test func aPauseIsSavedOnceTheBreathingAfterItIsRecorded() async {
    let audio = FakeAudioRecorder()
    let recorder = PauseClipRecorder(audioRecorder: audio)
    let pause = span(100, lasting: 20)

    recorder.update(pauses: [pause], nightStart: nightStart, now: nightStart.addingTimeInterval(124))
    #expect(audio.pauseClipRequests.isEmpty)
    recorder.update(pauses: [pause], nightStart: nightStart, now: nightStart.addingTimeInterval(125))
    recorder.update(pauses: [pause], nightStart: nightStart, now: nightStart.addingTimeInterval(200))
    await recorder.finish()

    #expect(audio.pauseClipRequests.map { $0.start.timeIntervalSince(nightStart) } == [92])
    #expect(audio.pauseClipRequests.map { $0.end.timeIntervalSince(nightStart) } == [125])
    #expect(recorder.pending.map(\.pause) == [pause])
  }

  @Test func aNightHoldsAtMostTenClipsAndLongerPausesWin() async {
    let audio = FakeAudioRecorder()
    let recorder = PauseClipRecorder(audioRecorder: audio)
    let pauses = (0..<12).map { span(Double($0) * 100, lasting: Double(10 + $0)) }

    for count in 1...pauses.count {
      recorder.update(pauses: Array(pauses.prefix(count)), nightStart: nightStart, now: nightStart.addingTimeInterval(5000))
      await recorder.finish()
    }

    #expect(recorder.pending.count == PauseClips.pendingPerNight)
    #expect(recorder.pending.map(\.pause.duration).min() == 12)
  }

  @Test func audioThatIsNoLongerHeldSavesNothing() async {
    let audio = FakeAudioRecorder()
    audio.savesPauseClips = false
    let recorder = PauseClipRecorder(audioRecorder: audio)

    recorder.update(pauses: [span(100, lasting: 20)], nightStart: nightStart, now: nightStart.addingTimeInterval(300))
    await recorder.finish()

    #expect(audio.pauseClipRequests.count == 1)
    #expect(recorder.pending.isEmpty)
  }

  // MARK: - When the night is saved

  private func commit(_ breathing: NightBreathing, in store: TestStore) throws -> NightRecord {
    let session = NightRecord.fixture(start: nightStart, hours: 7)
    session.breathing = breathing
    _ = try SessionCommitter(
      preferences: UserPreferences.isolated(), appConfig: AppConfig.isolated(),
      pendingSessionStore: FakePendingSessionStore(), checkpointStore: FakeSessionCheckpointStore(),
      storageLimitEnforcer: FakeStorageLimitEnforcer(), healthKitSync: FakeHealthKitSync(isAuthorized: false),
      snoreMeasurer: FakeSnoreMeasurer())
      .commit(session, in: store.context)
    return session
  }

  @Test func aNightAtTheSignLevelKeepsItsLongestClips() throws {
    let clips = try (0..<7).map { try clip(Double($0) * 1000, lasting: Double(15 + $0)) }

    let store = try TestStore()
    let session = try commit(breathing(pauses: 40, clips: clips), in: store)

    let kept = try #require(session.breathing?.clips)
    #expect(kept == Array(clips.suffix(5)))
    #expect(kept.allSatisfy(exists))
    #expect(!clips.prefix(2).contains(where: exists))
    removeFiles(pauseClipURLs(kept))
  }

  @Test func aNightBelowTheSignLevelKeepsNone() throws {
    let clips = try [clip(100, lasting: 30)]

    let store = try TestStore()
    let session = try commit(breathing(pauses: 39, clips: clips), in: store)

    #expect(session.breathing?.clips == nil)
    #expect(session.breathing?.pauses.count == 39)
    #expect(!exists(clips[0]))
  }

  // MARK: - Later

  private func cleanup(checkOn: Bool, requiresPro: Bool = false) -> PauseClipCleanup {
    let config = AppConfig.isolated()
    config.apply(
      flags: [FeatureFlag.apneaSigns.rawValue: true, FeatureFlag.apneaSignsRequiresPro.rawValue: requiresPro],
      tabs: [], learnTab: nil, updateGate: .none)
    let preferences = UserPreferences.isolated()
    preferences.apneaSignsEnabled = checkOn
    return PauseClipCleanup(preferences: preferences, appConfig: config)
  }

  private func insert(daysAgo: Double, pauses: Int, clips: [PauseClip] = [], in store: TestStore) throws -> NightRecord {
    let session = NightRecord.fixture(start: Date().addingTimeInterval(-daysAgo * 24 * 3600), hours: 7)
    session.breathing = breathing(pauses: pauses, clips: clips)
    return try store.insert(session, events: [])
  }

  @Test func whileTheCheckIsOffEveryClipGoes() throws {
    let store = try TestStore()
    let clips = try [clip(100, lasting: 20)]
    let night = try insert(daysAgo: 1, pauses: 40, clips: clips, in: store)

    cleanup(checkOn: false).prune(in: store.context)

    #expect(night.breathing?.clips == nil)
    #expect(!exists(clips[0]))
  }

  @Test func clipsOutsideTheWindowGoAndTheRestStay() throws {
    let store = try TestStore()
    let old = try [clip(100, lasting: 20)]
    let recent = try [clip(200, lasting: 20)]
    let oldNight = try insert(daysAgo: 31, pauses: 40, clips: old, in: store)
    let recentNight = try insert(daysAgo: 1, pauses: 40, clips: recent, in: store)

    cleanup(checkOn: true).prune(in: store.context)

    #expect(oldNight.breathing?.clips == nil)
    #expect(!exists(old[0]))
    #expect(recentNight.breathing?.clips == recent)
    #expect(exists(recent[0]))
    removeFiles(pauseClipURLs(recent))
  }

  /// Locked (needs Pro): the clips aren't deleted for that; the window still
  /// takes old ones.
  @Test func lockedKeepsRecentClipsAndTheWindowStillApplies() throws {
    let store = try TestStore()
    let old = try [clip(100, lasting: 20)]
    let recent = try [clip(200, lasting: 20)]
    let oldNight = try insert(daysAgo: 31, pauses: 40, clips: old, in: store)
    let recentNight = try insert(daysAgo: 1, pauses: 40, clips: recent, in: store)

    cleanup(checkOn: true, requiresPro: true).prune(in: store.context)

    #expect(oldNight.breathing?.clips == nil)
    #expect(recentNight.breathing?.clips == recent)
    #expect(exists(recent[0]))
    removeFiles(pauseClipURLs(recent))
  }

  @Test func whenTheReportFindsNoSignsEveryClipGoes() throws {
    let store = try TestStore()
    let clips = try [clip(100, lasting: 20)]
    let night = try insert(daysAgo: 1, pauses: 40, clips: clips, in: store)
    for day in 2...7 {
      _ = try insert(daysAgo: Double(day), pauses: 0, in: store)
    }

    cleanup(checkOn: true).prune(in: store.context)

    #expect(night.breathing?.clips == nil)
    #expect(!exists(clips[0]))
  }

  @Test func removeAllTakesEveryClip() throws {
    let store = try TestStore()
    let clips = try [clip(100, lasting: 20)]
    let night = try insert(daysAgo: 1, pauses: 40, clips: clips, in: store)

    cleanup(checkOn: true).removeAll(in: store.context)

    #expect(night.breathing?.clips == nil)
    #expect(!exists(clips[0]))
  }
}
