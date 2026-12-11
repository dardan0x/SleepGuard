public import SwiftUI

public enum RouterDestination: Hashable, Sendable {
  case recordingDetail(id: UUID)
  case sessionDetail(id: UUID)
  case liveSession
  case trends
  case last7Nights
  case calendar
}

/// A tab's own sheets. App-level modals (the end-of-night summary, prompts)
/// are `RootPresentation`s, presented by the app root.
public enum SheetDestination: Identifiable, Hashable, Sendable {
  case profileEditor
  case snoringPatterns
  /// Sleep Apnea Signs: Breathing and Snoring Patterns in one sheet (Debug builds).
  case apneaSigns

  public var id: String {
    switch self {
    case .profileEditor:
      "profileEditor"
    case .snoringPatterns:
      "snoringPatterns"
    case .apneaSigns:
      "apneaSigns"
    }
  }
}

@MainActor
@Observable
public final class RouterPath {
  public var path = NavigationPath()
  public var presentedSheet: SheetDestination?

  public init() {}

  public func navigate(to destination: RouterDestination) {
    path.append(destination)
  }

  public func navigateBack() {
    if !path.isEmpty {
      path.removeLast()
    }
  }

  public func navigateToRoot() {
    path.removeLast(path.count)
  }
}
