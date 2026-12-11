public import Config

/// Pro or not, as the test says.
@MainActor
public final class FakeProAccess: ProAccessProviding {
  public var hasPro: Bool

  public init(hasPro: Bool = false) {
    self.hasPro = hasPro
  }
}
