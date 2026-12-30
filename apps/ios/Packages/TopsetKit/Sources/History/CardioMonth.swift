import DesignSystem
import Foundation
import Store
import Training

/// The top of one kind of cardio's page: its month as a rack, a shelf a week, with a boot or a shoe standing on every
/// day it was done, and how much that comes to.
nonisolated struct CardioMonth: Hashable, Sendable {
    /// "35", "0.87" or "12".
    let number: String
    /// "mi this month", "mi in May" or "mi today".
    let unit: String
    let rack: DayRack

    /// This month, or the last one with any for a lifter who has been away: never a zero.
    ///
    /// - Parameter runs: every one of this kind, newest first; nil without any.
    init?(_ runs: [RunSummary], kind: CardioGroup, measure: CardioMeasure, now: Date) {
        guard let latest = runs.first else { return nil }
        let today = LocalDate.string(for: now)
        // One saved further east can already be on tomorrow.
        let last = min(latest.localDate, today)
        let month = last.prefix(7)
        let isNow = month == today.prefix(7)
        let within = runs.filter { min($0.localDate, today).hasPrefix(month) }
        let date = LocalDate.date(from: last) ?? now

        let figure = measure.total(within, noun: kind.noun)
        number = figure.number
        let isThisYear = last.prefix(4) == today.prefix(4)
        let name = date.formatted(isThisYear ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
        unit =
            if runs.count == 1 {
                Self.single(figure.unit, on: latest, today: today)
            } else if isNow {
                String(localized: "\(figure.unit) this month")
            } else {
                String(localized: "\(figure.unit) in \(name)")
            }

        let done = Set(within.compactMap { Int(min($0.localDate, today).suffix(2)) })
        let grid = MonthGrid(month: date)
        let weeks = stride(from: 0, to: grid.cells.count, by: 7).map { start in
            (0..<7).map { grid.cells.indices.contains(start + $0) ? grid.cells[start + $0].number : nil }
        }
        rack = DayRack(
            days: grid.weekdayLetters,
            shelves: weeks.enumerated().map { index, dates in
                .init(
                    id: "\(month)-\(index)", front: .dates(dates),
                    trained: Set(dates.indices.filter { dates[$0].map(done.contains) ?? false }), color: .blue,
                    spoken: "")
            }, item: RackItem(of: kind), now: isNow ? Int(today.suffix(2)).map(DayRack.Now.date) ?? .none : .none,
            spoken: String(localized: "\(name). \(kind.noun.title) on \(done.sorted().map(String.init).formatted())"))
    }

    /// "mi today" or "min on Dec 17", for the only one so far.
    static func single(_ unit: String, on run: RunSummary, today: String) -> String {
        if run.localDate >= today { return String(localized: "\(unit) today") }
        return String(localized: "\(unit) on \(run.startedAt.formatted(.dateTime.month(.abbreviated).day()))")
    }
}
