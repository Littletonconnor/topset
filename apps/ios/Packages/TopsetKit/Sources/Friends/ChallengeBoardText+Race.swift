import Contracts
import Foundation
import Store
import Training

/// A miles race's board: everyone by distance over the race so far, which
/// decides it, and how far the reader is from the next place.
extension ChallengeBoardText {
    /// Everyone joined, farthest over the race first, names breaking ties.
    static func raceTable(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { $0.state == .joined }.sorted {
            let left = $0.totalM ?? 0
            let right = $1.totalM ?? 0
            return left == right ? $0.displayName < $1.displayName : left > right
        }
    }

    /// "Ahead by 2.1 mi", "1.4 mi behind Maya", "Level with Maya".
    static func raceGap(_ challenge: ChallengeRecord, unit: WeightUnit = .current) -> String {
        let table = raceTable(challenge)
        let rule = String(localized: "Most \(ChallengeArrival.distanceWord) in 4 weeks wins")
        guard let mine = table.firstIndex(where: \.me) else { return rule }
        let total = table[mine].totalM ?? 0
        let other = mine == 0 ? (table.count > 1 ? table[1] : nil) : table[mine - 1]
        guard let other else { return rule }
        let gap = abs(total - (other.totalM ?? 0))
        let name = FriendsText.firstName(other.displayName)
        guard gap > 0 else { return "Level with \(name)" }
        return mine == 0
            ? "Ahead by \(ChallengeText.distance(gap, unit: unit))"
            : "\(ChallengeText.distance(gap, unit: unit)) behind \(name)"
    }

    /// "This week 3.2 mi", under each name.
    static func raceWeek(_ member: ChallengeMemberRecord, unit: WeightUnit = .current) -> String {
        "This week \(ChallengeText.distance(member.metres ?? 0, unit: unit))"
    }
}
