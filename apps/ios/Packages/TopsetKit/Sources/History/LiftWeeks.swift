import Foundation
import Store
import Training

/// What a lift's Frequency section draws, worked out once from its history:
/// in how many of the last 26 weeks the lift was done, one dot a week in rows
/// of 13, the weekday it mostly falls on, and when last. A count of weeks,
/// never a streak, so a week off is a quiet ring and nothing to lose.
nonisolated struct LiftWeeks: Hashable, Sendable {
    nonisolated struct Week: Hashable, Sendable, Identifiable {
        enum Kind: Hashable, Sendable {
            /// Not done that week: an empty ring.
            case off
            /// Done, with no hard sets: a grey dot.
            case light
            /// Done with hard sets: a green dot.
            case trained
        }

        let start: Date
        let kind: Kind
        /// Times the lift was done that week; above 1 it is written in the dot.
        let sessions: Int
        var id: Date { start }
    }

    /// Weeks shown, back from this one.
    static let span = 26
    /// Dots in a row: a quarter.
    static let perRow = 13
    /// Calendar weekdays, 1 = Sunday, as "mostly on Mondays" reads them.
    static let weekdays = ["Sundays", "Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays"]

    let weeks: [Week]
    /// Weeks with the lift, of `weeks.count`.
    let trained: Int
    /// "About once a week, mostly on Mondays."
    let detail: String
    /// "Mon, Dec 7".
    let last: String?
    /// "10 days ago", "Yesterday" or "Today".
    let ago: String?
    /// "21 of the last 26 weeks. About once a week, mostly on Mondays."
    let spoken: String
    /// The weeks in rows of 13, oldest first, each with the month it starts in: "Jun".
    let rows: [Row]

    nonisolated struct Row: Hashable, Sendable {
        let month: String
        let weeks: [Week]
    }

    init(_ history: ExerciseHistory, now: Date = .now, calendar: Calendar = .iso) {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let earliest = calendar.date(byAdding: .weekOfYear, value: -(Self.span - 1), to: thisWeek) ?? thisWeek
        let firstSession = history.sessions.last.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0.date)?.start }
        let start = max(earliest, firstSession ?? thisWeek)
        var done: [Date: (sessions: Int, hard: Double)] = [:]
        for session in history.sessions where session.date >= start {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: session.date)?.start else { continue }
            done[week, default: (0, 0)].sessions += 1
            done[week, default: (0, 0)].hard += session.sets.reduce(0) { $0 + SetMath.hardSetCredit($1) }
        }
        weeks = Self.starts(from: start, to: thisWeek, calendar: calendar).map { week in
            guard let entry = done[week] else { return Week(start: week, kind: .off, sessions: 0) }
            return Week(start: week, kind: entry.hard > 0 ? .trained : .light, sessions: entry.sessions)
        }
        trained = weeks.filter { $0.kind != .off }.count
        rows = Self.rows(weeks)
        let sessions = done.values.map(\.sessions).reduce(0, +)
        let perWeek = Double(sessions) / Double(max(weeks.count, 1))
        let recent = history.sessions.prefix(12).map { calendar.component(.weekday, from: $0.date) }
        detail = Self.detail(perWeek: perWeek, usual: Self.usualDay(recent))
        let latest = history.sessions.first?.date
        last = latest?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        ago = latest.map { Self.ago($0, now: now, calendar: calendar) }
        spoken = "\(trained) \(Self.ofWeeks(weeks.count)). \(detail)"
    }

    /// "of the last 26 weeks", or "this week" for a lift first done this week.
    var ofWeeks: String { Self.ofWeeks(weeks.count) }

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

    static func rows(_ weeks: [Week]) -> [Row] {
        stride(from: 0, to: weeks.count, by: perRow).map { index in
            let row = Array(weeks[index..<min(index + perRow, weeks.count)])
            let middle = row[0].start.addingTimeInterval(3 * 86_400)
            return Row(month: middle.formatted(.dateTime.month(.abbreviated)), weeks: row)
        }
    }

    /// "About once a week, mostly on Mondays."
    static func detail(perWeek: Double, usual: Int?) -> String {
        let rate: String =
            switch perWeek {
            case 1.7...: "About \(Int(perWeek.rounded())) times a week"
            case 0.75..<1.7: "About once a week"
            case 0.3..<0.75: "About every other week"
            default: "Now and then"
            }
        guard let usual else { return "\(rate)." }
        return "\(rate), mostly on \(Self.weekdays[usual - 1])."
    }

    /// The weekday (1 = Sunday) more than half these sessions fell on, if one did.
    static func usualDay(_ weekdays: [Int]) -> Int? {
        guard weekdays.count >= 2 else { return nil }
        let counts = Dictionary(grouping: weekdays, by: { $0 }).mapValues(\.count)
        guard let top = counts.max(by: { $0.value < $1.value }), top.value * 2 > weekdays.count else { return nil }
        return top.key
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
