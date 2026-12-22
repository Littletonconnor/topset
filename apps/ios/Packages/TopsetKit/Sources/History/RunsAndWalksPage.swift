import Foundation
import Store
import Training

/// Everything Runs and walks draws for one filter, worked out once per load
/// off the main actor, so changing the filter is instant.
nonisolated struct RunsAndWalksPage: Sendable {
    /// A week that has a run or walk, with them newest first.
    struct Week: Identifiable, Sendable {
        /// The Monday, "2026-12-21".
        let id: String
        let start: Date
        let metres: Double
        let outings: [RunSummary]
    }

    /// One record: what `LiftRecords.Cell` draws.
    struct Record: Sendable {
        let title: String
        let value: String
        let detail: String
        let isNew: Bool
    }

    struct Pace: Identifiable, Sendable {
        let id: String
        let date: Date
        /// Seconds per mile or km.
        let seconds: Double
    }

    /// How many weeks the chart holds.
    static let chartWeeks = 12

    /// The last 12 weeks, oldest first, empty ones too.
    let chart: [RunWeek]
    /// Every week with something in it, newest first.
    let weeks: [Week]
    /// The longest one in the chart's weeks (or ever, before them): a full bar in the list.
    let longest: Double
    /// Each timed run's mile (or km) time, oldest first. Empty for All: a walk
    /// and a run don't share a mile time.
    let paces: [Pace]
    /// Empty for All.
    let records: [Record]
    /// Every one of this kind, oldest first, and where each sits, so a run's
    /// page finds the few beside it without going through them all.
    private let oldestFirst: [RunSummary]
    private let position: [String: Int]

    /// How many a run's page stands it beside.
    static let besideCount = 10

    var thisWeek: RunWeek? { chart.last }

    /// The page for each filter.
    @concurrent
    static func pages(_ outings: [RunSummary], unit: RunUnit, today: String) async -> [RunKind: RunsAndWalksPage] {
        var pages: [RunKind: RunsAndWalksPage] = [:]
        for kind in RunKind.allCases {
            pages[kind] = RunsAndWalksPage(outings, kind: kind, unit: unit, today: today)
        }
        return pages
    }

    init(_ all: [RunSummary], kind: RunKind, unit: RunUnit, today: String) {
        let outings = all.filter { kind.includes(walk: $0.isWalk) }.sorted { $0.startedAt > $1.startedAt }
        oldestFirst = outings.reversed()
        position = Dictionary(oldestFirst.enumerated().map { ($1.id, $0) }) { first, _ in first }
        chart = RunWeek.last(Self.chartWeeks, of: outings.map(\.outing), through: today)
        weeks = Dictionary(grouping: outings) { LocalDay.weekStart($0.localDate) }
            .map { monday, outings in
                Week(
                    id: monday, start: LocalDate.date(from: monday) ?? .now,
                    metres: outings.map(\.metres).reduce(0, +), outings: outings)
            }
            .sorted { $0.id > $1.id }
        let first = chart.first?.monday ?? today
        let recent = outings.filter { $0.localDate >= first }
        longest = (recent.isEmpty ? outings : recent).map(\.metres).max() ?? 0
        guard kind != .all else {
            paces = []
            records = []
            return
        }
        paces = outings.reversed().compactMap { run in
            run.pace(unit).map { Pace(id: run.id, date: run.startedAt, seconds: $0) }
        }
        records = Self.records(outings, unit: unit, walks: kind == .walks)
    }

    /// The week a tapped bar scrolls to: that one, or the closest before it
    /// with something in it, or the oldest.
    func week(tapped monday: String) -> String? {
        (weeks.first { $0.id <= monday } ?? weeks.last)?.id
    }

    /// The latest ten when `run` is one of them, else the ten that end with
    /// it, oldest first. Empty when it stands alone.
    func beside(_ run: RunSummary) -> [RunSummary] {
        guard oldestFirst.count > 1, let index = position[run.id] else { return [] }
        let count = Self.besideCount
        let end = index >= oldestFirst.count - count ? oldestFirst.count : index + 1
        return Array(oldestFirst[max(0, end - count)..<end])
    }

    /// Fastest mile, 5K and longest; walks skip the 5K, which isn't a walking record.
    private static func records(_ runs: [RunSummary], unit: RunUnit, walks: Bool) -> [Record] {
        let records = RunRecords.of(runs.map(\.input), unit: unit)
        let newest = runs.first?.localDate
        func record(_ title: String, _ value: String, _ localDate: String) -> Record {
            let day = LocalDate.date(from: localDate)?.formatted(.dateTime.day().month(.abbreviated)) ?? localDate
            return Record(title: title, value: value, detail: day, isNew: localDate == newest)
        }
        var cells: [Record] = []
        if let split = records.fastestSplit {
            cells.append(
                record(
                    unit == .mi ? String(localized: "Fastest mile") : String(localized: "Fastest km"),
                    timeText(split.value), split.localDate))
        }
        if !walks, let fiveK = records.efforts.first(where: { $0.key == .fiveK }) {
            cells.append(record(fiveK.key.title, timeText(fiveK.value), fiveK.localDate))
        }
        if let longest = records.longest {
            cells.append(
                record(
                    walks ? String(localized: "Longest walk") : String(localized: "Longest run"),
                    DistanceUnit.long.text(longest.value), longest.localDate))
        }
        return cells
    }
}

nonisolated extension RunSummary {
    /// The run or walk as the week math reads it.
    var outing: RunWeek.Outing {
        RunWeek.Outing(localDate: localDate, metres: metres, seconds: seconds, isWalk: isWalk)
    }
}
