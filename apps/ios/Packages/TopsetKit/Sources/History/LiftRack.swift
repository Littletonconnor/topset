import DesignSystem
import Foundation
import Store

/// The rack over every workout of a lift: a plate for each, gold for a new best, on shelves of months or years with the
/// best weight on each one's front. Where a shelf would run out of room a plate stands for a week, then a month.
nonisolated struct LiftRack: Equatable, Sendable {
    nonisolated struct Shelf: Equatable, Identifiable, Sendable {
        /// Its first day.
        let id: Date
        /// "December", "Jul and Aug", "Jan to Mar" or "2025".
        let name: String
        /// Oldest first.
        let plates: [Plate]
        let workouts: Int
        let bests: Int
        /// "215 lb", the best on it.
        let detail: String?
    }

    nonisolated struct Plate: Equatable, Sendable {
        let isBest: Bool
        /// Next to the heaviest on the rack, which is 1.
        let size: Double
    }

    let shelves: [Shelf]
    /// Workouts in the range.
    let count: Int
    /// "56" and "workouts", over the rack.
    let number: String
    let unit: String
    let caption: String

    /// Plates a shelf has room for.
    static let mostPlates = 18
    static let mostShelves = 4
    /// The smallest plate that still reads as one.
    private static let smallest = 0.55

    /// - Parameters:
    ///   - rows: every workout, newest first.
    ///   - measure: what its number is; nil while there is none to show.
    init(
        _ rows: [SessionRows.Row], over period: ExerciseScreen.Period, measure: LiftMeasure?, now: Date = .now,
        calendar: Calendar = .iso
    ) {
        let start = period.start(from: now)
        let shown = Array(rows.prefix { $0.date >= start }.reversed())
        count = shown.count
        number = count.formatted()
        unit = SessionNoun.workout.word(count)
        guard let first = shown.first?.date, let last = shown.last?.date else {
            shelves = []
            caption = LiftDots.emptyNote
            return
        }
        let spans = Self.spans(period, from: first, to: max(now, last), calendar)
        let groups = spans.map { span in shown.filter { span.contains($0.date) } }
        let unit = [Calendar.Component.weekOfYear].first { unit in
            groups.contains { $0.count > Self.mostPlates }
                && groups.allSatisfy { Self.grouped($0, by: unit, calendar).count <= Self.mostPlates }
        }
        let isEach = groups.allSatisfy { $0.count <= Self.mostPlates }
        let grouping: Calendar.Component? = isEach ? nil : unit ?? .month
        let tallest = shown.compactMap(\.value).max() ?? 0
        shelves = zip(spans, groups).map { span, rows in
            let sets = grouping.map { Self.grouped(rows, by: $0, calendar) } ?? rows.map { [$0] }
            let values = rows.compactMap(\.value)
            let best = measure?.lessIsBetter == true ? values.min() : values.max()
            return Shelf(
                id: span.lowerBound, name: Self.name(span, isYear: calendar.isYear(span), calendar),
                plates: sets.map { set in
                    let value = set.compactMap(\.value).max() ?? tallest
                    return Plate(
                        isBest: set.contains(where: \.isBest),
                        size: tallest > 0 ? max(value / tallest, Self.smallest) : 1)
                }, workouts: rows.count, bests: rows.count(where: \.isBest),
                detail: measure == .gain ? nil : best.flatMap { measure?.text($0) })
        }
        let one =
            switch grouping {
            case nil: String(localized: "A plate for each workout.")
            case .weekOfYear: String(localized: "A plate for each week.")
            default: String(localized: "A plate for each month.")
            }
        let hasGold = shelves.contains { $0.bests > 0 }
        caption = hasGold ? String(localized: "\(one) Gold had a new best.") : one
    }

    // MARK: Shelves

    /// The time each shelf covers, the oldest first, none from before the first workout.
    private static func spans(
        _ period: ExerciseScreen.Period, from first: Date, to last: Date, _ calendar: Calendar
    ) -> [Range<Date>] {
        let month = { (date: Date) in calendar.dateInterval(of: .month, for: date)?.start ?? date }
        let adding = { (months: Int, date: Date) in calendar.date(byAdding: .month, value: months, to: date) ?? date }
        let end = adding(1, month(last))
        let size: Int
        switch period {
        case .month: return [month(first)..<end]
        case .sixMonths: size = 2
        case .year: size = 3
        case .all where first >= adding(-12, end): size = 3
        case .all:
            guard let year = calendar.dateInterval(of: .year, for: last)?.start else { return [first..<end] }
            return (0..<mostShelves).reversed().map { adding(-12 * $0, year)..<adding(-12 * ($0 - 1), year) }
                .filter { $0.upperBound > first }
        }
        return (0..<mostShelves).reversed().map { adding(-size * ($0 + 1), end)..<adding(-size * $0, end) }
            .filter { $0.upperBound > first }
    }

    private static func name(_ span: Range<Date>, isYear: Bool, _ calendar: Calendar) -> String {
        if isYear { return span.lowerBound.formatted(.dateTime.year()) }
        let last = calendar.date(byAdding: .day, value: -1, to: span.upperBound) ?? span.upperBound
        let months = (calendar.dateComponents([.month], from: span.lowerBound, to: span.upperBound).month ?? 1)
        let short = Date.FormatStyle.dateTime.month(.abbreviated)
        let (from, to) = (span.lowerBound.formatted(short), last.formatted(short))
        return switch months {
        case ...1: span.lowerBound.formatted(.dateTime.month(.wide))
        case 2: String(localized: "\(from) and \(to)")
        default: String(localized: "\(from) to \(to)")
        }
    }

    /// Rows in order, split wherever a new week or month starts.
    private static func grouped(
        _ rows: [SessionRows.Row], by unit: Calendar.Component, _ calendar: Calendar
    ) -> [[SessionRows.Row]] {
        var groups: [[SessionRows.Row]] = []
        for row in rows {
            if let last = groups.last?.last, calendar.isDate(last.date, equalTo: row.date, toGranularity: unit) {
                groups[groups.count - 1].append(row)
            } else {
                groups.append([row])
            }
        }
        return groups
    }
}

extension LiftRack {
    /// The shelves as DesignSystem draws them.
    var drawn: [KettlebellShelf] {
        shelves.map { shelf in
            KettlebellShelf(
                id: shelf.id.formatted(.iso8601), name: shelf.name, bells: shelf.plates.map(\.isBest),
                detail: shelf.detail, color: .blue, item: .plate, sizes: shelf.plates.map(\.size),
                count: shelf.workouts, bests: shelf.bests)
        }
    }
}

nonisolated extension Calendar {
    /// A whole year from its first day.
    fileprivate func isYear(_ span: Range<Date>) -> Bool {
        dateInterval(of: .year, for: span.lowerBound).map { $0.start == span.lowerBound && $0.end == span.upperBound }
            ?? false
    }
}
