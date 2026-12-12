import Foundation
import Store

/// A report's figures, worked out on the phone from the logged workouts in
/// its period: sessions and working sets, and for a weekly check-in the
/// change in sessions from the week before. The words are the AI's; these
/// numbers are always Topset's.
struct ReportFigures: Equatable {
    let sessions: Int
    let sets: Int
    /// "+1 vs last", "−2 vs last", or nil when there's no week before or no change.
    let sessionsDelta: String?

    /// - Parameters:
    ///   - weeks: finished weeks, newest first, as `ReportQuery.weeks` gives them.
    ///   - from: the period's first local date, "2026-12-01".
    ///   - to: the period's last local date.
    ///   - weekly: compare with the week before.
    init(weeks: [WeekReport], from: String, to: String, weekly: Bool) {
        let inPeriod = weeks.filter { $0.id >= Self.monday(of: from, in: weeks) && $0.id <= to }
        sessions = inPeriod.map(\.workouts).reduce(0, +)
        sets = inPeriod.map(\.workingSets).reduce(0, +)
        guard weekly, let this = inPeriod.first, let index = weeks.firstIndex(of: this), index + 1 < weeks.count
        else {
            sessionsDelta = nil
            return
        }
        let change = this.workouts - weeks[index + 1].workouts
        sessionsDelta = change == 0 ? nil : "\(change > 0 ? "+" : "−")\(abs(change)) vs last"
    }

    /// The week a date falls in, by its Monday's id, so a period that starts
    /// mid-week still counts that week.
    private static func monday(of date: String, in weeks: [WeekReport]) -> String {
        weeks.first { $0.id <= date }?.id ?? date
    }
}
