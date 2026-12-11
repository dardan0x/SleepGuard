/// What Sleep Apnea Signs offers this person: the one rule for the card, the
/// sheet, the Settings switch and recording (ADR 0013).
public enum ApneaSignsAccess: Equatable, Sendable {
  /// Not offered (`apneaSigns` off): no card, no switch, no listening.
  case hidden
  case available
  /// Offered, but needs Pro they don't have: the sheet is read-only with its
  /// report blurred, no switch, no listening.
  case locked

  public init(offered: Bool, requiresPro: Bool, hasPro: Bool) {
    if !offered {
      self = .hidden
    } else if requiresPro, !hasPro {
      self = .locked
    } else {
      self = .available
    }
  }

  @MainActor
  public init(config: any AppConfigProviding, pro: any ProAccessProviding) {
    self.init(
      offered: config.isEnabled(.apneaSigns), requiresPro: config.isEnabled(.apneaSignsRequiresPro),
      hasPro: pro.hasPro)
  }
}
