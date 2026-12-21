import Contracts
import Foundation
import Store

/// The words and numbers on a running challenge's board, one shape per
/// workout kind: a workouts duel by share of each plan, a lift duel by pace
/// against each level, a race by this week's place, and a goal by days done
/// together. Kept apart from the views so each is tested.
enum ChallengeBoardText {
    /// Rows a race shows before "All N people": the top 3, then the reader
    /// with the people just above and below.
    static let raceTop = 3

    static func me(_ challenge: ChallengeRecord) -> ChallengeMemberRecord? {
        challenge.members.first(where: \.me)
    }

    static func others(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { !$0.me && $0.state == .joined }
    }

    /// Days of plan done, 0 to 1; nil before any are planned.
    static func share(_ member: ChallengeMemberRecord) -> Double? {
        guard let trained = member.trained, let planned = member.planned, planned > 0 else { return nil }
        return min(1, Double(trained) / Double(planned))
    }

    /// "60%".
    static func percent(_ share: Double) -> String { "\(Int((share * 100).rounded()))%" }

    /// A workouts duel's line under the big number: "Riley 25% · more of your own plan wins".
    static func weekLine(_ challenge: ChallengeRecord) -> String {
        guard let other = others(challenge).first else { return "More of your own plan wins" }
        let theirs = share(other).map(percent) ?? "0%"
        return "\(FriendsText.firstName(other.displayName)) \(theirs) · more of your own plan wins"
    }

    /// A lift duel's line under the big number: "Riley 1.1× · the bigger multiple wins".
    static func duelLine(_ challenge: ChallengeRecord) -> String {
        guard let other = others(challenge).first, let pace = other.score else { return "The bigger multiple wins" }
        return "\(FriendsText.firstName(other.displayName)) \(ChallengeText.tenth(pace))× · the bigger multiple wins"
    }

    /// "Intermediate · ↑2.1%", or the level alone before a counting set.
    static func duelRow(_ member: ChallengeMemberRecord) -> String {
        let level = FriendsText.level(member.level)
        guard let gain = member.gainPct else { return level }
        return "\(level) · ↑\(ChallengeText.tenth(gain))%"
    }

    /// Everyone joined in a race, highest score first, names breaking ties.
    static func standings(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { $0.state == .joined }.sorted {
            let left = $0.score ?? 0
            let right = $1.score ?? 0
            return left == right ? $0.displayName < $1.displayName : left > right
        }
    }

    /// Which places a race shows, 0-based, with nil for a gap: the top 3,
    /// then the reader and the people either side. Never more than 7 rows.
    static func shownPlaces(count: Int, mine: Int?) -> [Int?] {
        var places = Set(0..<min(raceTop, count))
        if let mine { places.formUnion([mine - 1, mine, mine + 1].filter { (0..<count).contains($0) }) }
        var shown: [Int?] = []
        for place in places.sorted() {
            if let last = shown.last ?? nil, place > last + 1 { shown.append(nil) }
            shown.append(place)
        }
        return shown
    }

    /// "1st", "2nd", "3rd", "11th".
    static func ordinal(_ place: Int) -> String {
        let tens = place % 100
        let suffix: String
        if (11...13).contains(tens) {
            suffix = "th"
        } else {
            switch place % 10 {
            case 1: suffix = "st"
            case 2: suffix = "nd"
            case 3: suffix = "rd"
            default: suffix = "th"
            }
        }
        return "\(place)\(suffix)"
    }

    /// A race's line under the place: "40 points behind Maya", "Ahead by 20 points".
    static func raceLine(_ challenge: ChallengeRecord) -> String {
        let table = standings(challenge)
        guard let mine = table.firstIndex(where: \.me) else { return "Points for plan days and new bests" }
        let score = table[mine].score ?? 0
        if mine == 0 {
            guard table.count > 1 else { return "Points for plan days and new bests" }
            let gap = score - (table[1].score ?? 0)
            return gap > 0
                ? "Ahead by \(ChallengeText.points(gap))" : "Level with \(FriendsText.firstName(table[1].displayName))"
        }
        let above = table[mine - 1]
        let gap = (above.score ?? 0) - score
        return gap > 0
            ? "\(ChallengeText.points(gap)) behind \(FriendsText.firstName(above.displayName))"
            : "Level with \(FriendsText.firstName(above.displayName))"
    }

    /// "4 of 4 days".
    static func days(_ member: ChallengeMemberRecord) -> String? {
        guard let trained = member.trained, let planned = member.planned else { return nil }
        return "\(trained) of \(planned) days"
    }

    /// A goal together: days done by everyone, by the reader, and the target.
    static func together(_ challenge: ChallengeRecord) -> (all: Int, mine: Int, target: Int) {
        let joined = challenge.members.filter { $0.state != .invited }
        let all = joined.compactMap(\.trained).reduce(0, +)
        let target = joined.compactMap(\.planned).reduce(0, +)
        return (all, me(challenge)?.trained ?? 0, target)
    }

    /// How far through its dates a challenge is today, 0 to 1: where a goal's pace mark sits.
    static func elapsed(_ challenge: ChallengeRecord, today: String) -> Double {
        guard let start = LocalDate.date(from: challenge.startsOn), let end = LocalDate.date(from: challenge.endsOn),
            let now = LocalDate.date(from: today)
        else { return 0 }
        let total = (Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0) + 1
        let done = (Calendar.current.dateComponents([.day], from: start, to: now).day ?? 0) + 1
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(done) / Double(total)))
    }

    /// What a goal still needs: "60 days to go", or "Goal reached".
    static func toGo(_ challenge: ChallengeRecord) -> String {
        let sums = together(challenge)
        let left = sums.target - sums.all
        guard left > 0 else { return "Goal reached" }
        return left == 1 ? "1 day to go" : "\(left) days to go"
    }
}
