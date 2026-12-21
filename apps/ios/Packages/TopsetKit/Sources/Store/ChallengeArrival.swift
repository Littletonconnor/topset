import Contracts
import Foundation
import Training

/// A challenge result that just came down: what it is called on Friends and in
/// its notification ("Your workouts duel with Alex is in"), and which results
/// are news. Only a result that ended in the last two days, that the phone did
/// not have before and the lifter has not opened is news, and a sync announces
/// at most one, the newest: a phone restoring a year of results stays quiet.
public enum ChallengeArrival {
    /// Days after a challenge ends that its result is still news.
    static let freshDays = 2

    /// "miles", or "km" for a kilogram lifter: the word in every distance
    /// challenge's name, so each lifter reads their own unit.
    public static var distanceWord: String { DistanceUnit.long.symbol() == .miles ? "miles" : "km" }

    /// "Miles" or "Km", to start a name: "Miles duel", "Km duel".
    public static var distanceTitle: String { DistanceUnit.long.symbol() == .miles ? "Miles" : "Km" }

    /// "Your workouts duel with Alex is in", "This week's workouts race is in".
    public static func title(_ result: ChallengeResultRecord) -> String {
        let others = result.members.filter { !$0.me }
        let with =
            others.count == 1
            ? others.first.map { " with \($0.displayName.split(separator: " ").first ?? "")" } ?? "" : ""
        switch result.kind {
        case .week: return String(localized: "Your workouts duel\(with) is in")
        case .both: return String(localized: "Your week together\(with) is in")
        case .duel:
            let lift = result.exerciseID.map { "\(Catalog.name($0)) duel" } ?? "lift duel"
            return String(localized: "Your \(lift)\(with) is in")
        case .miles: return String(localized: "Your \(distanceWord) duel\(with) is in")
        case .leagueWeek: return String(localized: "This week's workouts race is in")
        case .season: return String(localized: "The workouts race season is in")
        case .goal: return String(localized: "Your workouts together result is in")
        case .milesGoal: return String(localized: "Your \(distanceWord) together result is in")
        case .milesWeek: return String(localized: "This week's \(distanceWord) race is in")
        case .milesRace: return String(localized: "The \(distanceWord) race is in")
        }
    }

    /// The newest result worth a notification, or nil. Nil too before the
    /// phone has ever held challenges, so a first sync or a restore says nothing.
    public static func news(
        _ new: ChallengesRecord, old: ChallengesRecord?, seen: Set<String>, today: String
    ) -> ChallengeResultRecord? {
        let calendar = Calendar.current
        guard let old, let day = LocalDate.date(from: today, calendar: calendar),
            let cutoff = calendar.date(byAdding: .day, value: -freshDays, to: day)
        else { return nil }
        let since = LocalDate.string(for: cutoff, calendar: calendar)
        let known = Set(old.past.map(\.id))
        return new.past.filter { !known.contains($0.id) && !seen.contains($0.id) && $0.to >= since }
            .max { $0.to < $1.to }
    }
}
