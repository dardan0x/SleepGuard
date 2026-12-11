import AudioEngine
import Foundation
import SleepCore

/// Saves a clip of each breathing pause the finder confirms while a night
/// records (Sleep Apnea Signs, ADR 0013): a little breathing before it, the
/// quiet, and the breathing after. At most `PauseClips.pendingPerNight` are
/// kept; `SessionCommitter` decides which stay. Its own audio and files: the
/// snoring clip and detection never see it.
@MainActor
final class PauseClipRecorder {
  private let audioRecorder: any AudioRecording
  /// The night's clips so far.
  private(set) var pending: [PauseClip] = []
  /// Pauses already sent to be saved.
  private var handled = 0
  private var saves: [Task<Void, Never>] = []

  init(audioRecorder: any AudioRecording) {
    self.audioRecorder = audioRecorder
  }

  /// The finder's pauses so far, after each buffer. A pause is saved once the
  /// breathing after it has been recorded.
  func update(pauses: [NightBreathing.Span], nightStart: Date, now: Date) {
    while handled < pauses.count {
      let pause = pauses[handled]
      let span = PauseClips.span(of: pause)
      guard nightStart.addingTimeInterval(span.end) <= now else { return }
      handled += 1
      let start = nightStart.addingTimeInterval(span.start)
      let end = nightStart.addingTimeInterval(span.end)
      saves.append(Task { await self.save(pause, from: start, to: end) })
    }
  }

  /// Waits for the clips being saved.
  func finish() async {
    for save in saves {
      await save.value
    }
    saves = []
  }

  /// Deletes every clip of a night that is thrown away.
  func discard() async {
    await finish()
    removeFiles(pauseClipURLs(pending))
    pending = []
  }

  private func save(_ pause: NightBreathing.Span, from start: Date, to end: Date) async {
    guard let name = await audioRecorder.savePauseClip(from: start, to: end, id: UUID()) else { return }
    let (kept, dropped) = PauseClips.adding(PauseClip(pause: pause, fileName: name), to: pending)
    pending = kept
    if let dropped { removeFiles(pauseClipURLs([dropped])) }
  }
}
