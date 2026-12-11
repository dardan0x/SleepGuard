public import SwiftData

/// Deletes pause clips (Sleep Apnea Signs) that are no longer needed. Fake:
/// `FakePauseClipCleanup`.
@MainActor
public protocol PauseClipCleaning: AnyObject {
  /// Deletes the clips of nights outside the report's window, every clip
  /// when the report finds no signs, and every clip while the check is off.
  func prune(in context: ModelContext)
  /// Deletes every pause clip: the person turned the check off.
  func removeAll(in context: ModelContext)
}
