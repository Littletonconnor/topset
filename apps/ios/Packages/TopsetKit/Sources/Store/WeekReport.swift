import Foundation
import Training

/// One finished calendar week's numbers, worked out on the phone from the
/// workouts it holds, so every week has a report even with no AI. When an
/// AI saved a check-in for the week, it rides along.
public struct WeekReport: Identifiable, Hashable, Sendable {
    /// Monday's local date, "2026-12-07".
    public var id: String
    public var start: Date
    public var end: Date
    public var workouts: Int
    public var workingSets: Int
    /// The week's AI check-in, by the id Program › Reports opens it with.
    public var checkInID: String?
    public var checkInHeadline: String?

    public init(
        id: String, start: Date, end: Date, workouts: Int, workingSets: Int, checkInID: String? = nil,
        checkInHeadline: String? = nil
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.workouts = workouts
        self.workingSets = workingSets
        self.checkInID = checkInID
        self.checkInHeadline = checkInHeadline
    }

    /// "Dec 7–13".
    public var label: String {
        let last = end.addingTimeInterval(-1)
        let from = start.formatted(.dateTime.month(.abbreviated).day())
        let sameMonth = Calendar.iso.component(.month, from: start) == Calendar.iso.component(.month, from: last)
        let to = sameMonth ? last.formatted(.dateTime.day()) : last.formatted(.dateTime.month(.abbreviated).day())
        return "\(from)–\(to)"
    }

    /// The finished weeks from the first workout to last week, newest first.
    /// A week with no workouts still shows, so a gap reads as a gap.
    public static func weeks(
        workouts: [(startedAt: Date, figures: WorkoutFigures)],
        checkIns: [(id: String, from: String, headline: String)],
        now: Date,
        limit: Int = 26
    ) -> [WeekReport] {
        guard let first = workouts.map(\.startedAt).min(),
            let current = Calendar.iso.dateInterval(of: .weekOfYear, for: now),
            var week = Calendar.iso.dateInterval(of: .weekOfYear, for: first)
        else { return [] }
        let byFrom = Dictionary(checkIns.map { ($0.from, $0) }) { newer, _ in newer }
        var reports: [WeekReport] = []
        while week.start < current.start {
            let inWeek = workouts.filter { week.contains($0.startedAt) && $0.startedAt < week.end }
            let id = LocalDate.string(for: week.start, calendar: .iso)
            let checkIn = byFrom[id]
            reports.append(
                WeekReport(
                    id: id, start: week.start, end: week.end, workouts: inWeek.count,
                    workingSets: inWeek.map(\.figures.workingSets).reduce(0, +),
                    checkInID: checkIn?.id, checkInHeadline: checkIn?.headline))
            week = DateInterval(start: week.end, duration: week.duration)
        }
        return Array(reports.reversed().prefix(limit))
    }
}

extension Calendar {
    /// Weeks start on Monday, in the phone's time zone: the calendar weeks Topset reports on.
    public static var iso: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .current
        return calendar
    }
}
