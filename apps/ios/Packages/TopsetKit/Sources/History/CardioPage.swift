import Foundation
import Store
import Training

/// Everything a cardio page draws, worked out once per load off the main actor.
/// Cardio itself adds up in time and leads to each kind; a kind's own page says how fast, how
/// far and how hard. A lifter who does only one kind has that page from the start.
nonisolated struct CardioPage: Hashable, Sendable {
    /// One kind on the page of all cardio.
    nonisolated struct Kind: Hashable, Sendable, Identifiable {
        let kind: CardioGroup
        /// The last one's exercise, for the picture.
        let exerciseID: String
        /// "2 this week", or the day of the last one.
        let detail: String
        /// This week's time; nil without any.
        let value: String?

        var id: CardioGroup { kind }
    }

    /// Days listed before the row that leads to all of them.
    static let latest = 5

    /// Nil for all cardio together.
    let kind: CardioGroup?
    /// Everything on the page, newest first.
    let runs: [RunSummary]
    let sky: CardioSky?
    let kinds: [Kind]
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
    static func make(_ all: [RunSummary], kind: CardioGroup?, unit: RunUnit, now: Date) async -> CardioPage {
        CardioPage(all, kind: kind, unit: unit, now: now)
    }

    /// - Parameters:
    ///   - all: every piece of cardio, newest first.
    ///   - asked: the kind asked for; nil for all of it.
    init(_ all: [RunSummary], kind asked: CardioGroup?, unit: RunUnit, now: Date) {
        let byKind = Dictionary(grouping: all) { CardioGroup.of($0.exerciseID) }
        let kind = asked ?? (byKind.count == 1 ? byKind.keys.first : nil)
        let runs = kind.map { byKind[$0] ?? [] } ?? all
        let measure = CardioMeasure(runs, kind: kind)
        let monday = LocalDay.weekStart(LocalDate.string(for: now))
        self.kind = kind
        self.runs = runs
        sky = runs.isEmpty ? nil : CardioSky(runs, kind: kind, measure: measure, now: now)
        kinds = kind == nil ? Self.kinds(byKind, monday: monday, now: now) : []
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

    /// The one with the most time this week first, then the one done last.
    private static func kinds(_ byKind: [CardioGroup: [RunSummary]], monday: String, now: Date) -> [Kind] {
        let rows: [(row: Kind, seconds: Double, last: Date)] = byKind.compactMap { kind, runs in
            guard let latest = runs.first else { return nil }
            let week = runs.filter { $0.localDate >= monday }
            let seconds = week.compactMap(\.seconds).reduce(0, +)
            let detail =
                week.isEmpty
                ? RunningWords().date(latest.startedAt, now: now) : String(localized: "\(week.count) this week")
            let row = Kind(
                kind: kind, exerciseID: latest.exerciseID, detail: detail,
                value: seconds > 0 ? lengthText(seconds) : nil)
            return (row, seconds, latest.startedAt)
        }
        return rows.sorted { ($0.seconds, $0.last) > ($1.seconds, $1.last) }.map(\.row)
    }
}
