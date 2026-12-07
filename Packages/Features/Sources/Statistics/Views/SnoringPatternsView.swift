import Config
import FactoryKit
import Services
import SleepCore
import SleepGuardContentKit
import SleepStore
import SwiftData
public import SwiftUI

/// The Snoring Patterns sheet: loads the report and turns it on and off. The
/// shared `SnoringPatternsContent` draws every state (ADR 0006).
@MainActor
public struct SnoringPatternsView: View {
  @Injected(\.userPreferences) private var userPreferences
  @Injected(\.snoreMeasurer) private var snoreMeasurer
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  @State private var viewState: SnoringPatternsState = .loading

  public init() {}

  public var body: some View {
    SnoringPatternsContent(
      state: viewState,
      onTurnOn: { userPreferences.snoringPatternsEnabled = true },
      onTurnOff: turnOff,
      onRetry: loadReport,
      onClose: { dismiss() })
      .task(id: userPreferences.snoringPatternsEnabled) { await load() }
  }

  /// The report from what is stored, then again once new clips are measured.
  private func load() async {
    guard userPreferences.snoringPatternsEnabled else {
      withAnimation { viewState = .off }
      return
    }
    loadReport()
    await snoreMeasurer.measureNewClips(in: modelContext)
    guard !Task.isCancelled else { return }
    loadReport()
  }

  private func loadReport() {
    let now = Date.now
    let newState: SnoringPatternsState
    do {
      let nights = try SleepStore.measuredNights(since: SnoringPatterns.windowStart(now: now), in: modelContext)
      newState = .loaded(SnoringPatterns.make(from: nights, now: now))
    } catch {
      newState = .failed
    }
    withAnimation { viewState = newState }
  }

  private func turnOff() {
    userPreferences.snoringPatternsEnabled = false
    snoreMeasurer.removeMeasurements(in: modelContext)
  }
}
