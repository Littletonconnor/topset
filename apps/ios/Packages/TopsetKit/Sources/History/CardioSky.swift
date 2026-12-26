import Foundation
import Store
import Training

/// What the sky over a cardio page says: one big number, a bar for each week
/// (or day of a first week, or mile of a run), and a line on the ground.
nonisolated struct CardioSky: Hashable, Sendable {
    nonisolated struct Bar: Hashable, Sendable, Identifiable {
        /// A day, "2026-12-21", or a mile's place.
        let id: String
        /// 0 to 1; 0 has nothing in it.
        let share: Double
        /// "8.7" and "mi", which take the big number's place while the bar is touched.
        let number: String
        let unit: String
        /// "Nov 2–8", "Wed, Dec 23" or "Mile 5".
        let name: String
        /// Over the bar, "9:05"; nil where there is no room.
        var top: String?
        /// Under it, "Mon" or "5".
        var label: String?

        var isEmpty: Bool { share <= 0 }
    }

    /// Weeks shown at most.
    static let weeks = 8
    /// From this many bars on there is room for a date at each end.
    static let labelsBothEndsFrom = 4

    let title: String
    let number: String
    let unit: String
    /// "This week · 8.7 last week".
    let note: String
    /// The first to the last; empty for a class with only its time.
    let bars: [Bar]
    /// The bar the big number is, or on a run the fastest mile.
    let marked: Bar.ID?
    /// "8 of 8 weeks", then " · 14 runs" more quietly.
    let ground: String
    let groundMore: String

    /// The last weeks of a page, or its days while it is a week old.
    /// - Parameters:
    ///   - runs: everything on the page, newest first and never empty.
    ///   - kind: nil for all cardio together.
    init(_ runs: [RunSummary], kind: CardioGroup?, measure: CardioMeasure, now: Date, calendar: Calendar = .iso) {
        let today = LocalDate.string(for: now)
        let thisMonday = LocalDay.weekStart(today)
        let byWeek = Dictionary(grouping: runs) { min(LocalDay.weekStart($0.localDate), thisMonday) }
        let first = byWeek.keys.min() ?? thisMonday
        let latest = byWeek.keys.max() ?? thisMonday
        let lead = byWeek[latest] ?? []
        let total = Self.total(lead, measure)
        title = kind?.title ?? String(localized: "Cardio")
        (number, unit) = measure.figure(total)

        if first == thisMonday {
            bars = Self.days(lead, monday: thisMonday, measure)
            let days = Set(lead.map(\.localDate))
            marked = days.max()
            note = String(localized: "Your first week")
            ground = Self.dayCount(days.count)
            groundMore = String(localized: " this week")
            return
        }
        // Left alone for longer than the chart, it ends on the last week there was one.
        let isAway = LocalDay.daysBetween(latest, thisMonday) / 7 >= Self.weeks
        let last = isAway ? latest : thisMonday
        let count = min(Self.weeks, LocalDay.daysBetween(first, last) / 7 + 1)
        let mondays = (0..<count).reversed().map { LocalDay.adding(-7 * $0, to: last) }
        bars = Self.weekBars(mondays, byWeek, measure, thisMonday: thisMonday)
        marked = latest
        let before = Self.total(byWeek[LocalDay.adding(-7, to: latest)] ?? [], measure)
        note =
            latest == thisMonday && before > 0
            ? String(localized: "This week · \(measure.figure(before).number) last week")
            : Self.weekName(latest, thisMonday: thisMonday)

        let start = mondays.first.flatMap { LocalDate.date(from: $0) } ?? now
        let end = isAway ? LocalDate.date(from: LocalDay.adding(6, to: last)) ?? now : now
        let often = LiftFrequency(
            runs.map(\.startedAt), of: kind?.noun ?? .workout, since: start, now: end,
            calendar: calendar)
        ground = "\(often.value) \(often.unit)"
        let days = Set((byWeek[thisMonday] ?? []).map(\.localDate)).count
        if !often.countsWeeks {
            groundMore = ""
        } else if kind == nil, days > 0 {
            groundMore = String(localized: " · \(Self.dayCount(days)) this week")
        } else {
            groundMore = " · \(often.detail)"
        }
    }

    private static func total(_ runs: [RunSummary], _ measure: CardioMeasure) -> Double {
        runs.map(measure.amount).reduce(0, +)
    }

    private static func dayCount(_ days: Int) -> String {
        days == 1 ? String(localized: "1 day") : String(localized: "\(days) days")
    }

    private static func days(_ runs: [RunSummary], monday: String, _ measure: CardioMeasure) -> [Bar] {
        let days = (0..<7).map { LocalDay.adding($0, to: monday) }
        let amounts = days.map { day in total(runs.filter { $0.localDate == day }, measure) }
        let most = amounts.max() ?? 0
        return zip(days, amounts).map { day, amount in
            let figure = measure.figure(amount)
            let date = LocalDate.date(from: day) ?? .now
            return Bar(
                id: day, share: most > 0 ? amount / most : 0, number: figure.number, unit: figure.unit,
                name: RunningWords().date(date), label: date.formatted(.dateTime.weekday(.abbreviated)))
        }
    }

    private static func weekBars(
        _ mondays: [String], _ byWeek: [String: [RunSummary]], _ measure: CardioMeasure, thisMonday: String
    ) -> [Bar] {
        let amounts = mondays.map { total(byWeek[$0] ?? [], measure) }
        let most = amounts.max() ?? 0
        return zip(mondays, amounts).map { monday, amount in
            let figure = measure.figure(amount)
            var bar = Bar(
                id: monday, share: most > 0 ? amount / most : 0, number: figure.number, unit: figure.unit,
                name: weekName(monday, thisMonday: thisMonday))
            if monday == mondays.last {
                bar.label = monday == thisMonday ? String(localized: "This week") : dayText(monday)
            } else if monday == mondays.first, mondays.count >= labelsBothEndsFrom {
                bar.label = dayText(monday)
            }
            return bar
        }
    }

    private static func dayText(_ day: String) -> String {
        LocalDate.date(from: day)?.formatted(.dateTime.month(.abbreviated).day()) ?? day
    }

    /// "This week", "Last week" or "Dec 7–13".
    static func weekName(_ monday: String, thisMonday: String) -> String {
        switch LocalDay.daysBetween(monday, thisMonday) / 7 {
        case ...0: String(localized: "This week")
        case 1: String(localized: "Last week")
        default: weekText(LocalDate.date(from: monday) ?? .now)
        }
    }

    /// "Dec 7–13", "Nov 30–Dec 6".
    private static func weekText(_ start: Date, calendar: Calendar = .iso) -> String {
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        let sameMonth = calendar.component(.month, from: start) == calendar.component(.month, from: end)
        let from = start.formatted(.dateTime.month(.abbreviated).day())
        let to = sameMonth ? end.formatted(.dateTime.day()) : end.formatted(.dateTime.month(.abbreviated).day())
        return "\(from)\u{2013}\(to)"
    }
}
