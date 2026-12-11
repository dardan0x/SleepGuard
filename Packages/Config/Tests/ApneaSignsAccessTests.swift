import Config
import ConfigTestSupport
import Models
import Testing

/// Hidden without the flag; free until Pro is required; then only with Pro.
@MainActor
struct ApneaSignsAccessTests {
  @Test(arguments: [
    (false, false, false, ApneaSignsAccess.hidden),
    (false, true, true, .hidden),
    (true, false, false, .available),
    (true, true, true, .available),
    (true, true, false, .locked),
  ])
  func theRule(_ offered: Bool, _ requiresPro: Bool, _ hasPro: Bool, _ expected: ApneaSignsAccess) {
    #expect(ApneaSignsAccess(offered: offered, requiresPro: requiresPro, hasPro: hasPro) == expected)
  }

  @Test func fromTheFlagsAndPro() {
    let config = AppConfig.isolated()
    #expect(ApneaSignsAccess(config: config, pro: FakeProAccess()) == .hidden)
    config.setOverride(.apneaSigns, true)
    #expect(ApneaSignsAccess(config: config, pro: FakeProAccess()) == .available)
    config.setOverride(.apneaSignsRequiresPro, true)
    #expect(ApneaSignsAccess(config: config, pro: FakeProAccess()) == .locked)
    #expect(ApneaSignsAccess(config: config, pro: FakeProAccess(hasPro: true)) == .available)
  }

  @Test func nobodyHasProBeforePurchasesShip() {
    #expect(ProAccess().hasPro == false)
  }
}
