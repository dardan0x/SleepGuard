import Foundation
import Models
import Observation
import SleepAudioKit
import SleepLogging

/// Plays the Sleep Apnea Signs sheet's pause clips, one at a time, through
/// SleepGuardShared's `ClipPlayerEngine` (enhanced: quiet breathing is
/// boosted). Tapping the playing clip stops it. Owns the audio engine, so it
/// is a state owner (`ClipPlaybackController` lives in Recordings, which a
/// feature can't import).
@MainActor
@Observable
final class PauseClipPlayer {
  /// The file name of the clip playing.
  private(set) var playing: String?
  @ObservationIgnored private let player = ClipPlayerEngine()
  /// A clip was loaded: the engine is set up and can be stopped.
  @ObservationIgnored private var isLoaded = false
  /// Finds a clip's file; `nil` when it is gone.
  @ObservationIgnored private let resolve: (String) -> URL?

  init(resolve: @escaping (String) -> URL? = AudioFileURLResolver.resolve) {
    self.resolve = resolve
    player.onInterruption = { [weak self] in self?.playing = nil }
  }

  func toggle(_ name: String) {
    let wasPlaying = playing == name
    stop()
    guard !wasPlaying, let url = resolve(name) else { return }
    do {
      let duration = try player.load(url)
      isLoaded = true
      try player.play(from: 0, for: duration) { [weak self] in
        if self?.playing == name { self?.playing = nil }
      }
      playing = name
    } catch {
      Log.playback.error("Pause clip playback failed: \(error.localizedDescription, privacy: .public)")
    }
  }

  func stop() {
    if isLoaded { player.stop() }
    isLoaded = false
    playing = nil
  }
}
