import Foundation
import Store
import Training

/// What a lift's Frequency section draws, worked out once from its history:
/// in how many of the last 26 weeks the lift was done, one bar a week as
/// tall as its hard sets, and when last. A count of weeks, never a streak,
/// so a week off is a quiet dot and nothing to lose.
nonisolated struct LiftWeeks: Hashable, Sendable {
    nonisolated struct Bar: Hashable, Sendable, Identifiable {
        enum Kind: Hashable, Sendable {
            /// Not done that week: a small dot.
            case off
            /// Done, with no hard sets: a short grey bar.
            case light
            /// Hard sets that week: a green bar as tall as them.
            case hard
        }

        let start: Date
        let kind: Kind
        /// 0 to 1 of the bar area.
        let height: Double
        /// "Jul" on the first week of a month.
        let month: String?
        var id: Date { start }
    }

    /// Weeks shown, back from this one.
    static let span = 26
    /// The bar scale tops out at no fewer hard sets than this, so one set never fills it.
    static let fullFrom = 4.0

    let bars: [Bar]
    /// Weeks with the lift, of `bars.count`.
    let trained: Int
    /// "About once a week, 4 hard sets each time."
    let detail: String
    /// "Mon, Dec 7".
    let last: String?
    /// "10 days ago", "Yesterday" or "Today".
    let ago: String?
    /// "21 of the last 26 weeks. About once a week, 4 hard sets each time."
    let spoken: String

    init(_ history: ExerciseHistory, now: Date = .now, calendar: Calendar = .iso) {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let earliest = calendar.date(byAdding: .weekOfYear, value: -(Self.span - 1), to: thisWeek) ?? thisWeek
        let firstSession = history.sessions.last.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0.date)?.start }
        let start = max(earliest, firstSession ?? thisWeek)
        var weeks: [Date: (sessions: Int, hard: Double)] = [:]
        for session in history.sessions where session.date >= start {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: session.date)?.start else { continue }
            let hard = session.sets.reduce(0) { $0 + SetMath.hardSetCredit($1) }
            weeks[week, default: (0, 0)].sessions += 1
            weeks[week, default: (0, 0)].hard += hard
        }
        let starts = Self.starts(from: start, to: thisWeek, calendar: calendar)
        let top = max(weeks.values.map(\.hard).max() ?? 0, Self.fullFrom)
        var lastMonth: Int?
        bars = starts.map { week in
            let month = calendar.component(.month, from: week.addingTimeInterval(3 * 86_400))
            defer { lastMonth = month }
            let middle = week.addingTimeInterval(3 * 86_400)
            let label = lastMonth != nil && lastMonth != month ? middle.formatted(.dateTime.month(.abbreviated)) : nil
            guard let entry = weeks[week] else { return Bar(start: week, kind: .off, height: 0, month: label) }
            if entry.hard <= 0 { return Bar(start: week, kind: .light, height: 0.12, month: label) }
            return Bar(start: week, kind: .hard, height: max(0.12, entry.hard / top), month: label)
        }
        trained = bars.filter { $0.kind != .off }.count
        let sessions = weeks.values.map(\.sessions).reduce(0, +)
        let hard = weeks.values.map(\.hard).reduce(0, +)
        let perWeek = Double(sessions) / Double(max(bars.count, 1))
        detail = Self.detail(perWeek: perWeek, hardEach: hard / Double(max(sessions, 1)))
        let latest = history.sessions.first?.date
        last = latest?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        ago = latest.map { Self.ago($0, now: now, calendar: calendar) }
        spoken = "\(trained) \(Self.ofWeeks(bars.count)). \(detail)"
    }

    /// "of the last 26 weeks", or "this week" for a lift first done this week.
    var ofWeeks: String { Self.ofWeeks(bars.count) }

    static func ofWeeks(_ count: Int) -> String {
        count <= 1 ? String(localized: "this week") : "of the last \(count) weeks"
    }

    static func starts(from start: Date, to end: Date, calendar: Calendar) -> [Date] {
        var weeks: [Date] = []
        var week = start
        while week <= end {
            weeks.append(week)
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: week) else { break }
            week = next
        }
        return weeks
    }

    /// "About once a week, 4 hard sets each time."
    static func detail(perWeek: Double, hardEach: Double) -> String {
        let rate: String =
            switch perWeek {
            case 1.7...: "About \(Int(perWeek.rounded())) times a week"
            case 0.75..<1.7: "About once a week"
            case 0.3..<0.75: "About every other week"
            default: "Now and then"
            }
        let sets = Int(hardEach.rounded())
        return sets > 0 ? "\(rate), \(sets) hard \(sets == 1 ? "set" : "sets") each time." : "\(rate)."
    }

    static func ago(_ date: Date, now: Date, calendar: Calendar) -> String {
        let from = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: from, to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ..<1: return String(localized: "Today")
        case 1: return String(localized: "Yesterday")
        default: return "\(days) days ago"
        }
    }
}

nonisolated extension LiftWeeks {
    /// Builds the weeks off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory) async -> LiftWeeks {
        LiftWeeks(history)
    }
}
