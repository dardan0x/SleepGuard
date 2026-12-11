/// Whether this person has Pro. Always `false` until purchases ship; then a
/// StoreKit-backed type answers, and callers don't change (ADR 0013).
@MainActor
public protocol ProAccessProviding: AnyObject {
  var hasPro: Bool { get }
}
