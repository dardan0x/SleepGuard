import Foundation
import Testing
@testable import Statistics

/// The Sleep Apnea Signs sheet's pause clip player. Playing real audio is
/// checked on a device; these cover what it does without a file.
@MainActor
struct PauseClipPlayerTests {
  @Test func aClipWhoseFileIsGoneDoesNotPlay() {
    let player = PauseClipPlayer(resolve: { _ in nil })
    player.toggle("pause-gone.m4a")
    #expect(player.playing == nil)
  }

  @Test func anUnreadableFileDoesNotPlay() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pause-\(UUID().uuidString).m4a")
    try Data("not audio".utf8).write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    let player = PauseClipPlayer(resolve: { _ in url })
    player.toggle(url.lastPathComponent)
    #expect(player.playing == nil)
  }

  @Test func stopLeavesNothingPlaying() {
    let player = PauseClipPlayer(resolve: { _ in nil })
    player.stop()
    #expect(player.playing == nil)
  }
}
