import Foundation
import Store
import Training

/// What Cardio draws in miles for one filter, runs, walks or both, worked out once per load
/// off the main actor, so changing the filter is instant.
nonisolated struct RunsAndWalksPage: Sendable {
    /// A week that has a run or walk, with its days newest first.
    struct Week: Identifiable, Sendable {
        /// The Monday, "2026-12-21".
        let id: String
        let start: Date
        let metres: Double
        let days: [RunDay]
    }

    /// One record: what `LiftRecords.Cell` draws.
    struct Record: Sendable {
        let title: String
        let value: String
        let detail: String
        let isNew: Bool
        /// The seconds or metres behind `value`, and the day, to tell whose it is.
        let amount: Double
        let localDate: String
        /// The fastest mile or km, which a run's page marks on its bar.
        var isSplit = false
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
    /// The day with the most distance in the chart's weeks (or ever, before them): a full bar in the list.
    let longest: Double
    /// Each timed run's mile (or km) time, oldest first. Empty for All: a walk
    /// and a run don't share a mile time.
    let paces: [Pace]
    /// Empty for All.
    let records: [Record]
    /// How many of this kind there are: the only one holds no record worth naming.
    private let count: Int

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
        let outings = all.filter { $0.isOnFoot && kind.includes(walk: $0.isWalk) }.sorted {
            $0.startedAt > $1.startedAt
        }
        count = outings.count
        chart = RunWeek.last(Self.chartWeeks, of: outings.map(\.outing), through: today)
        let days = RunDay.days(outings, unit: unit)
        weeks = Dictionary(grouping: days) { LocalDay.weekStart($0.id) }
            .map { monday, days in
                Week(
                    id: monday, start: LocalDate.date(from: monday) ?? .now,
                    metres: days.map(\.metres).reduce(0, +), days: days)
            }
            .sorted { $0.id > $1.id }
        let first = chart.first?.monday ?? today
        let recent = days.filter { $0.id >= first }
        longest = (recent.isEmpty ? days : recent).map(\.metres).max() ?? 0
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

    /// The records `run` still holds, for its own page: none once a later one beat it.
    func held(by run: RunSummary, unit: RunUnit) -> [Record] {
        guard count > 1 else { return [] }
        let own = Self.records([run], unit: unit, walks: run.isWalk)
        return records.filter { record in
            own.contains {
                $0.title == record.title && $0.amount == record.amount && $0.localDate == record.localDate
            }
        }
    }

    /// Fastest mile, 5K and longest; walks skip the 5K, which isn't a walking record.
    private static func records(_ runs: [RunSummary], unit: RunUnit, walks: Bool) -> [Record] {
        let records = RunRecords.of(runs.map(\.input), unit: unit)
        let newest = runs.first?.localDate
        func record(_ title: String, _ value: String, _ amount: Double, _ localDate: String) -> Record {
            let day = LocalDate.date(from: localDate)?.formatted(.dateTime.day().month(.abbreviated)) ?? localDate
            return Record(
                title: title, value: value, detail: day, isNew: localDate == newest, amount: amount,
                localDate: localDate)
        }
        var cells: [Record] = []
        if let split = records.fastestSplit {
            var cell = record(
                unit == .mi ? String(localized: "Fastest mile") : String(localized: "Fastest km"),
                timeText(split.value), split.value, split.localDate)
            cell.isSplit = true
            cells.append(cell)
        }
        if !walks, let fiveK = records.efforts.first(where: { $0.key == .fiveK }) {
            cells.append(record(fiveK.key.title, timeText(fiveK.value), fiveK.value, fiveK.localDate))
        }
        if let longest = records.longest {
            cells.append(
                record(
                    walks ? String(localized: "Longest walk") : String(localized: "Longest run"),
                    DistanceUnit.long.text(longest.value), longest.value, longest.localDate))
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
