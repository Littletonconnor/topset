import DesignSystem
import Foundation
import Store

/// The pages a week is read on, a morning, an evening and a night: what got better, where the goals stand and the
/// one thing for next week. A program's last week opens on what it came to and ends on what's next.
enum WeekStep: Hashable {
    case week, goals
    /// What the program came to, in its last week.
    case results
    /// New maxes for the next run, asked before what's next.
    case maxes
    case next

    /// - Parameters:
    ///   - canChange: there is a next week to change.
    ///   - asksMaxes: the last week has new maxes to offer, or just took them.
    static func list(_ week: WeeklyCheckIn, canChange: Bool, asksMaxes: Bool) -> [WeekStep] {
        if week.asksWhatsNext { return asksMaxes ? [.results, .maxes, .next] : [.results, .next] }
        return [.week] + (week.goalsCounted > 0 ? [.goals] : []) + (canChange ? [.next] : [])
    }

    var light: TrailLight {
        switch self {
        case .week: .day
        case .goals, .results: .dusk
        case .maxes, .next: .night
        }
    }

    /// The button that opens it: "Your goals".
    func opens(_ week: WeeklyCheckIn) -> String {
        switch self {
        case .week, .results: String(localized: "Your week")
        case .goals: String(localized: "Your goals")
        case .maxes: String(localized: "Your maxes")
        case .next: week.asksWhatsNext ? String(localized: "What’s next?") : Self.ahead(week)
        }
    }

    /// "Next week", or "This week" once it is under way.
    static func ahead(_ week: WeeklyCheckIn) -> String {
        week.isNextUnderWay && week.hasProgram ? String(localized: "This week") : String(localized: "Next week")
    }
}
