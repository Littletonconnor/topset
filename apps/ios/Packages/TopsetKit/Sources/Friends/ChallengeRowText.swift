import Contracts
import Foundation
import Store

/// A running challenge's name, for Friends and Workout complete: a race by
/// who it is with, and the kinds from before races by theirs until they end.
enum ChallengeRowText {
    private static func others(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { !$0.me && $0.state != .left }
    }

    /// "Race with Riley", "Back Squat duel with Riley", "12-week race with Maya and 4 more",
    /// "Workouts together in December": what it is, then who or when.
    static func title(_ challenge: ChallengeRecord) -> String {
        let names = others(challenge).map { FriendsText.firstName($0.displayName) }
        let with: String =
            switch names.count {
            case 0: ""
            case 1: " with \(names[0])"
            default: " with \(names[0]) and \(names.count - 1) more"
            }
        switch challenge.kind {
        case .week, .miles: return "Race\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(ChallengeText.duel(challenge.exerciseID))\(with)"
        case .league: return "12-week race\(with)"
        case .milesRace: return "4-week \(ChallengeArrival.distanceWord) race\(with)"
        case .goal: return "Workouts together in \(month(challenge.startsOn))"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together in \(month(challenge.startsOn))"
        }
    }

    /// "December", from the month number in "2026-12-14": a lookup, no date parsing or formatting per row.
    private static func month(_ date: String) -> String {
        let parts = date.split(separator: "-")
        guard parts.count == 3, let number = Int(parts[1]), (1...12).contains(number) else { return "This month" }
        return monthNames[number - 1]
    }

    private static let monthNames = Calendar.current.standaloneMonthSymbols
}
