public import Observation

/// No purchases yet: nobody has Pro.
@MainActor
@Observable
public final class ProAccess: ProAccessProviding {
  public static let shared = ProAccess()

  public init() {}

  public var hasPro: Bool { false }
}
