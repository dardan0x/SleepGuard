import Foundation
import ModelsTestSupport
import SleepCore
import SleepStore
import Testing

/// The report doesn't change on its way through the store: the sheet reads
/// the same nights SleepCore's rules were given.
@MainActor
struct SnoringPatternsStoreTests {
  @Test func storedNightsGiveTheSameReport() throws {
    let now = Date(timeIntervalSinceReferenceDate: 815_000_000)
    let nights = SampleNights.make(count: 30, before: now)
    let store = try TestStore()
    for night in nights {
      store.context.insert(NightRecord.make(from: night))
    }
    try store.context.save()

    let stored = try SleepStore.measuredNights(since: SnoringPatterns.windowStart(now: now), in: store.context)

    let result = SnoringPatterns.make(from: stored, now: now)
    #expect(result == SnoringPatterns.make(from: nights.map { MeasuredNight(night: $0) }, now: now))
    guard case .report = result else {
      Issue.record("Thirty nights should give a report")
      return
    }
  }
}
