import Foundation
import Store

/// One calendar month for Consistency: its days Monday first, each marked
/// trained or not, and how many days were trained. Built once per Home load,
/// so the widget body only reads.
nonisolated struct MonthDays: Equatable, Sendable {
    struct Day: Equatable, Identifiable, Sendable {
        let number: Int
        let trained: Bool
        let isToday: Bool
        /// Still ahead of today, drawn faint.
        let isFuture: Bool
        var id: Int { number }
    }

    /// "Dec": the short month name.
    let name: String
    /// Empty cells before the 1st, so the 1st sits under its weekday.
    let leading: Int
    let days: [Day]

    /// Days trained in the month.
    var trained: Int { days.count(where: \.trained) }

    /// The month `back` months before the one holding `now`.
    init(back: Int, now: Date, trainedOn: Set<String>, calendar: Calendar = .iso) {
        let anchor = calendar.date(byAdding: .month, value: -back, to: now) ?? now
        let start = calendar.dateInterval(of: .month, for: anchor)?.start ?? calendar.startOfDay(for: anchor)
        let count = calendar.range(of: .day, in: .month, for: start)?.count ?? 30
        let month = calendar.component(.month, from: start)
        var named = calendar
        named.locale = calendar.locale ?? .current
        let symbols = named.shortMonthSymbols
        name = symbols[(month - 1 + symbols.count) % symbols.count]
        // Weekday 1 is Sunday; Monday-first columns put Monday at 0.
        leading = (calendar.component(.weekday, from: start) + 5) % 7
        let today = calendar.startOfDay(for: now)
        days = (0..<count).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            return Day(
                number: offset + 1,
                trained: trainedOn.contains(LocalDate.string(for: date, calendar: calendar)),
                isToday: date == today,
                isFuture: date > today)
        }
    }

    /// This month against last month: "2 more than Nov", "Same as Nov",
    /// "12 in all of Nov". Nil when last month had no training to compare.
    static func comparison(this: MonthDays, last: MonthDays) -> String? {
        guard last.trained > 0 else { return nil }
        let difference = this.trained - last.trained
        if difference > 0 { return "\(difference) more than \(last.name)" }
        if difference == 0 { return "Same as \(last.name)" }
        return "\(last.trained) in all of \(last.name)"
    }
}
