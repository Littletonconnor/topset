import Foundation
import Store
import Training

/// Everything a cardio page draws, worked out once per load off the main actor,
/// every span at once, so switching between them is instant.
/// Cardio itself adds up in time and leads to each kind; a kind's own page says how fast, how
/// far and how hard. A lifter who does only one kind has that page from the start.
nonisolated struct CardioPage: Hashable, Sendable {
    /// One kind on the page of all cardio.
    nonisolated struct Kind: Hashable, Sendable, Identifiable {
        let kind: CardioGroup
        /// The last one's exercise, for the picture.
        let exerciseID: String
        /// "2 this week" or "14 rides", or the day of the last one.
        let detail: String
        /// The span's time; nil without any.
        let value: String?

        var id: CardioGroup { kind }
    }

    /// Days listed before the row that leads to all of them.
    static let latest = 5

    /// Nil for all cardio together.
    let kind: CardioGroup?
    /// Everything on the page, newest first.
    let runs: [RunSummary]
    let trends: [CardioSpan: CardioTrend]
    let figures: [CardioFigure]
    /// Every day with some, newest first.
    let days: [CardioEntry]
    /// How many of them the page lists.
    let shown: Int
    /// "This week" or "Latest".
    let listTitle: String
    /// "All 14 runs"; nil when the page lists them all.
    let more: String?

    @concurrent
    static func make(
        _ all: [RunSummary], steps: [String: Int], kind: CardioGroup?, unit: RunUnit
    ) async -> CardioPage {
        CardioPage(all, steps: steps, kind: kind, unit: unit, now: .now)
    }

    /// - Parameters:
    ///   - all: every piece of cardio, newest first.
    ///   - steps: by local day, for the page of all of it.
    ///   - asked: the kind asked for; nil for all of it.
    init(_ all: [RunSummary], steps: [String: Int] = [:], kind asked: CardioGroup?, unit: RunUnit, now: Date) {
        let kinds = Set(all.map { CardioGroup.of($0.exerciseID) })
        let kind = asked ?? (kinds.count == 1 ? kinds.first : nil)
        let runs = kind.map { kind in all.filter { CardioGroup.of($0.exerciseID) == kind } } ?? all
        let measure = CardioMeasure(runs, kind: kind)
        let monday = LocalDay.weekStart(LocalDate.string(for: now))
        self.kind = kind
        self.runs = runs
        let source = CardioTrend.Source(
            runs: runs, kind: kind, steps: asked == nil ? steps : [:], measure: measure, unit: unit, now: now)
        trends = Dictionary(uniqueKeysWithValues: CardioSpan.allCases.map { ($0, CardioTrend(source, span: $0)) })
        figures = kind == nil ? [] : CardioFigure.all(runs, measure: measure, unit: unit, now: now)
        days = RunDay.days(runs).map {
            CardioEntry($0, inTime: measure == .time, unit: unit, now: now)
        }
        let thisWeek = days.count { $0.id >= monday }
        let isWeek = thisWeek > 0 && (kind == nil || thisWeek == days.count)
        shown = isWeek ? thisWeek : min(days.count, Self.latest)
        listTitle = isWeek ? String(localized: "This week") : String(localized: "Latest")
        more =
            shown == days.count
            ? nil : kind.map { $0.noun.all(runs.count) } ?? String(localized: "All workouts")
    }
}

nonisolated extension CardioPage.Kind {
    /// The one with the most time in the span first, then the one done last.
    /// - Parameters:
    ///   - runs: every piece of cardio, newest first.
    ///   - start: the span's first day.
    static func all(_ runs: [RunSummary], since start: String, span: CardioSpan, now: Date) -> [Self] {
        let byKind = Dictionary(grouping: runs) { CardioGroup.of($0.exerciseID) }
        let rows: [(row: Self, seconds: Double, last: Date)] = byKind.compactMap { kind, runs in
            guard let latest = runs.first else { return nil }
            let within = runs.filter { $0.localDate >= start }
            let seconds = within.compactMap(\.seconds).reduce(0, +)
            let detail =
                if within.isEmpty {
                    RunningWords().date(latest.startedAt, now: now)
                } else if span == .week {
                    String(localized: "\(within.count) this week")
                } else {
                    kind.noun.count(within.count)
                }
            let row = Self(
                kind: kind, exerciseID: latest.exerciseID, detail: detail,
                value: seconds > 0 ? lengthText(seconds) : nil)
            return (row, seconds, latest.startedAt)
        }
        return rows.sorted { ($0.seconds, $0.last) > ($1.seconds, $1.last) }.map(\.row)
    }
}
