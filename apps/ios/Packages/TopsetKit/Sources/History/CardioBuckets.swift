import Foundation
import Store
import Training

/// The days, weeks, months or years a span is cut into, one for each bar, and
/// the same length of time before it.
nonisolated struct CardioBuckets: Hashable, Sendable {
    /// One bar's days, from the first up to but not including `end`.
    nonisolated struct Bucket: Hashable, Sendable, Identifiable {
        /// Its first day, "2026-12-21".
        let id: String
        let end: String
        /// "Wed, Dec 23", "Dec 7–13", "December 2026" or "2025".
        let name: String
        /// Under the bar; nil where there is no room.
        let label: String?

        func holds(_ day: String) -> Bool { day >= id && day < end }
    }

    nonisolated enum Length: Hashable, Sendable {
        case day, week, month, year

        /// "20 min" "a day".
        var each: String {
            switch self {
            case .day: String(localized: "a day")
            case .week: String(localized: "a week")
            case .month: String(localized: "a month")
            case .year: String(localized: "a year")
            }
        }
    }

    let span: CardioSpan
    let today: String
    /// Oldest first.
    let all: [Bucket]
    let length: Length
    /// The days the span is set against; nil for all of it.
    let before: Range<String>?
    /// As much of `before` as the span has had so far: on a Thursday, last week up to its Thursday. What adds up is
    /// set against this, so a week that has just begun never reads as a bad one.
    var beforeSoFar: Range<String>? {
        guard let before else { return nil }
        let back =
            switch span {
            case .week: 7
            case .sixMonths: 364
            case .year: 365
            case .month, .all: 0
            }
        guard back > 0 else { return before }
        let end = min(before.upperBound, LocalDay.adding(1 - back, to: today))
        return before.lowerBound..<max(before.lowerBound, end)
    }

    /// Weeks while everything is newer than this, so a first month is more than one bar.
    private static let weeksUpTo = 70
    /// Months up to this many, then years.
    private static let monthsUpTo = 24
    /// The most bars that each have room for a word.
    private static let labels = 7

    /// - Parameters:
    ///   - first: the first day with anything in it, which all of it starts from.
    init(_ span: CardioSpan, today: String, first: String) {
        self.span = span
        self.today = today
        let monday = LocalDay.weekStart(today)
        let month = Self.monthStart(today)
        switch span {
        case .week:
            all = Self.days(from: monday, count: 7) { _ in true }
            length = .day
            before = LocalDay.adding(-7, to: monday)..<monday
        case .month:
            let start = LocalDay.adding(-29, to: today)
            all = Self.days(from: start, count: 30) { ($0 + 1) % 7 == 0 }
            length = .day
            before = LocalDay.adding(-30, to: start)..<start
        case .sixMonths:
            let start = LocalDay.adding(-7 * 25, to: monday)
            all = Self.weeks(from: start, count: 26)
            length = .week
            before = LocalDay.adding(-364, to: start)..<LocalDay.adding(7 - 364, to: monday)
        case .year:
            let start = Self.adding(months: -11, to: month)
            all = Self.months(from: start, count: 12)
            length = .month
            before = Self.adding(months: -12, to: start)..<start
        case .all:
            before = nil
            let start = min(first, today)
            let count = Self.monthCount(from: start, to: today)
            if LocalDay.daysBetween(start, today) < Self.weeksUpTo {
                let from = LocalDay.weekStart(start)
                all = Self.weeks(from: from, count: LocalDay.daysBetween(from, monday) / 7 + 1)
                length = .week
            } else if count <= Self.monthsUpTo {
                all = Self.months(from: Self.monthStart(start), count: count)
                length = .month
            } else {
                all = Self.years(from: Self.year(start), to: Self.year(today))
                length = .year
            }
        }
    }

    // MARK: Cutting

    private static func days(from start: String, count: Int, isLabelled: (Int) -> Bool) -> [Bucket] {
        (0..<count).map { index in
            let day = LocalDay.adding(index, to: start)
            let date = LocalDate.date(from: day) ?? .now
            let label = count == 7 ? date.formatted(.dateTime.weekday(.abbreviated)) : dayText(day)
            return Bucket(
                id: day, end: LocalDay.adding(1, to: day), name: RunningWords().date(date),
                label: isLabelled(index) ? label : nil)
        }
    }

    /// Named by the month where each begins, or by their Mondays while there are few.
    private static func weeks(from start: String, count: Int) -> [Bucket] {
        (0..<count).map { index in
            let monday = LocalDay.adding(7 * index, to: start)
            let end = LocalDay.adding(7, to: monday)
            let isNewMonth = monthStart(LocalDay.adding(-1, to: end)) != monthStart(LocalDay.adding(-1, to: monday))
            let label: String? =
                if count <= 12 {
                    count <= labels || index.isMultiple(of: 3) ? dayText(monday) : nil
                } else {
                    isNewMonth && index < count - 1
                        ? LocalDate.date(from: LocalDay.adding(-1, to: end))?
                            .formatted(.dateTime.month(.abbreviated)) : nil
                }
            return Bucket(id: monday, end: end, name: CardioWeekList.weekText(monday), label: label)
        }
    }

    /// Their first letters while there are a year of them, and a name every so often past it.
    private static func months(from start: String, count: Int) -> [Bucket] {
        let step = (count + labels - 1) / labels
        return (0..<count).map { index in
            let first = adding(months: index, to: start)
            let date = LocalDate.date(from: first) ?? .now
            let isShown = count <= 12 || (count - 1 - index).isMultiple(of: step)
            let isWord = count > 12 || count <= labels || index == count - 1
            return Bucket(
                id: first, end: adding(months: 1, to: first),
                name: date.formatted(.dateTime.month(.wide).year()),
                label: isShown ? date.formatted(.dateTime.month(isWord ? .abbreviated : .narrow)) : nil)
        }
    }

    private static func years(from first: Int, to last: Int) -> [Bucket] {
        let step = (last - first + labels) / labels
        return (first...max(first, last)).map { year in
            Bucket(
                id: "\(year)-01-01", end: "\(year + 1)-01-01", name: String(year),
                label: (last - year).isMultiple(of: step) ? String(year) : nil)
        }
    }

    // MARK: Months of a local day

    private static func year(_ day: String) -> Int { Int(day.prefix(4)) ?? 0 }
    private static func month(_ day: String) -> Int { Int(day.dropFirst(5).prefix(2)) ?? 1 }

    static func monthStart(_ day: String) -> String { day.prefix(7) + "-01" }

    static func adding(months: Int, to day: String) -> String {
        let count = year(day) * 12 + month(day) - 1 + months
        let (year, month) = (count / 12, count % 12 + 1)
        return "\(year)-\(month < 10 ? "0" : "")\(month)-01"
    }

    private static func monthCount(from start: String, to end: String) -> Int {
        year(end) * 12 + month(end) - year(start) * 12 - month(start) + 1
    }

    /// "Dec 3".
    private static func dayText(_ day: String) -> String {
        LocalDate.date(from: day)?.formatted(.dateTime.month(.abbreviated).day()) ?? day
    }
}
