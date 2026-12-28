import Foundation
import Store
import Training

/// What one span of a cardio page shows: its big number, a chart for each thing
/// that can be charted, and what the time went into.
nonisolated struct CardioTrend: Hashable, Sendable {
    /// Nil before the first.
    let headline: CardioHeadline?
    let charts: [CardioChart]
    /// Each kind on the page of all cardio; none on a kind's own.
    let kinds: [CardioPage.Kind]
}

nonisolated extension CardioTrend {
    /// Everything a page is worked out from.
    struct Source {
        /// Everything on the page, newest first.
        let runs: [RunSummary]
        /// Nil for all cardio together.
        let kind: CardioGroup?
        /// By local day; empty on a page asked for by its kind.
        let steps: [String: Int]
        let measure: CardioMeasure
        let unit: RunUnit
        let now: Date
    }

    init(_ source: Source, span: CardioSpan) {
        let (runs, unit) = (source.runs, source.unit)
        let today = LocalDate.string(for: source.now)
        let first = [runs.last?.localDate, source.steps.keys.min()].compactMap { $0 }.min() ?? today
        let buckets = CardioBuckets(span, today: today, first: first)
        headline = CardioHeadline(runs, measure: source.measure, in: buckets, now: source.now)
        // One workout's chart is a single bar that says again what the page already does.
        let timed = source.kind == nil ? runs.filter { CardioGroup.of($0.exerciseID) == .runs } : runs
        charts = [
            CardioChart.steps(source.steps, in: buckets),
            // All cardio has only the runs' own: a walk's mile among them would read as slowing down.
            timed.count < Self.fewest
                ? nil
                : CardioChart.rate(
                    timed, title: source.kind == nil ? Self.runTitle(unit) : nil, in: buckets, unit: unit),
            runs.count < Self.fewest ? nil : CardioChart.amount(runs, measure: source.measure, in: buckets),
        ].compactMap { $0 }
        kinds =
            source.kind == nil
            ? CardioPage.Kind.all(runs, since: buckets.all.first?.id ?? "", span: span, now: source.now) : []
    }

    /// Workouts before there is anything over time to draw.
    private static let fewest = 2

    private static func runTitle(_ unit: RunUnit) -> String {
        unit == .mi ? String(localized: "Run mile time") : String(localized: "Run km time")
    }
}
