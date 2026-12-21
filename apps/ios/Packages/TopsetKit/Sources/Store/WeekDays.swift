import Foundation

/// The seven days of the current week for Home's strip, Monday first like
/// program weeks, each marked trained or not.
public nonisolated struct WeekDays {
    public struct Day: Identifiable, Hashable, Sendable {
        public let date: Date
        /// "M", "T", "W": the very short weekday symbol.
        public let letter: String
        public let number: Int
        public let isToday: Bool
        public let trained: Bool
        public var id: Date { date }
    }

    public let interval: DateInterval
    public let days: [Day]

    public init(containing now: Date, trainedOn: Set<String> = [], calendar: Calendar = .iso) {
        let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? now
        interval = DateInterval(start: start, end: end)
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        days = (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let weekday = calendar.component(.weekday, from: date)
            return Day(
                date: date,
                letter: symbols[(weekday - 1) % symbols.count],
                number: calendar.component(.day, from: date),
                isToday: calendar.isDate(date, inSameDayAs: now),
                trained: trainedOn.contains(Self.key(date, calendar: calendar))
            )
        }
    }

    /// "2026-12-11": matches `Workout.localDate`.
    public static func key(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
