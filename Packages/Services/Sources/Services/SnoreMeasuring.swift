public import SwiftData

/// Finds the snores in stored clips, for Snoring Patterns. Fake: `FakeSnoreMeasurer`.
@MainActor
public protocol SnoreMeasuring: AnyObject {
  /// Measures the clips in the report's window that have no current
  /// measurement, newest first. Does nothing while the feature, the person's
  /// switch or the rhythm finding is off. Run it before storage limits are
  /// enforced: they delete clips.
  func measureNewClips(in context: ModelContext) async
  /// Forgets every measurement: the person turned the report off.
  func removeMeasurements(in context: ModelContext)
}
