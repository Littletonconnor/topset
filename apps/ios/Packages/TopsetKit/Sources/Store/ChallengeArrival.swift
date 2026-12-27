import Contracts
import Foundation
import Training

/// A challenge result that just came down: what it is called on Friends and in
/// its notification ("Your challenge with Alex is over"), and which results
/// are news. Only a result that ended in the last two days, that the phone did
/// not have before and the lifter has not opened is news, and a sync announces
/// at most one, the newest: a phone restoring a year of results stays quiet.
public enum ChallengeArrival {
    /// Days after a challenge ends that its result is still news.
    static let freshDays = 2

    /// "miles", or "km" for a kilogram lifter: the word in every distance
    /// challenge's name, so each lifter reads their own unit.
    public static var distanceWord: String { DistanceUnit.long.symbol() == .miles ? "miles" : "km" }

    /// "Miles" or "Km", to start a name: "Miles together".
    public static var distanceTitle: String { DistanceUnit.long.symbol() == .miles ? "Miles" : "Km" }

    /// "Your challenge with Alex is over", "Your challenge with 3 friends is over", "This week of your 12-week race is over".
    public static func title(_ result: ChallengeResultRecord) -> String {
        let others = result.members.filter { !$0.me }
        let with =
            others.count == 1
            ? others.first.map { " with \($0.displayName.split(separator: " ").first ?? "")" } ?? ""
            : others.isEmpty ? "" : " with \(others.count) friends"
        switch result.kind {
        case .week, .miles, .minutes, .ball, .bingo, .sun, .relay, .match, .pushUps, .mostReps,
            .deck, .hang, .fastestMile, .firstMiles:
            return String(localized: "Your challenge\(with) is over")
        case .both: return String(localized: "Your week together\(with) is over")
        case .duel:
            let lift = result.exerciseID.map { "\(Catalog.name($0)) challenge" } ?? "one lift challenge"
            return String(localized: "Your \(lift)\(with) is over")
        case .leagueWeek: return String(localized: "This week of your 12-week race is over")
        case .season: return String(localized: "Your 12-week race is over")
        case .goal: return String(localized: "Your workouts together challenge is over")
        case .milesGoal: return String(localized: "Your \(distanceWord) together challenge is over")
        case .milesWeek: return String(localized: "This week of your 4-week race is over")
        case .milesRace: return String(localized: "Your 4-week race is over")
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
