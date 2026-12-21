import Contracts
import Foundation

/// A league season's end, from its weekly results still on the phone: each
/// member's weeks as points, the best 10 that counted toward the champion
/// drawn solid and the rest faint, and three ink awards. Ties share an award.
struct SeasonRecapText: Equatable {
    struct Member: Identifiable, Equatable {
        let id: String
        /// "You", or a friend's first name.
        let name: String
        let me: Bool
        /// Each week's points, as a share of the season's best week, 0 to 1;
        /// nil for a week with no result.
        let weeks: [Double?]
        /// Which weeks counted toward the champion: the best 10.
        let counted: [Bool]
    }

    struct Award: Identifiable, Equatable {
        /// "Most improved".
        let name: String
        let symbol: String
        /// "You", "Alex and Riley".
        let who: String
        var id: String { name }
    }

    let members: [Member]
    let awards: [Award]

    /// Nil for anything but a season, or before its weeks are on the phone.
    init?(_ season: ChallengeResultRecord, past: [ChallengeResultRecord]) {
        guard season.kind == .season else { return nil }
        let weeks = past.filter { $0.challengeID == season.challengeID && $0.kind == .leagueWeek }
            .sorted { $0.from < $1.from }
        guard !weeks.isEmpty else { return nil }
        let top = weeks.flatMap(\.members).map(\.score).max() ?? 0
        let order = season.members.filter(\.me) + season.members.filter { !$0.me }
        members = order.map { member in
            let points = weeks.map { week in week.members.first { $0.athleteID == member.athleteID }?.score }
            return Member(
                id: member.athleteID, name: Self.name(member), me: member.me,
                weeks: points.map { point in point.map { top > 0 ? $0 / top : 0 } },
                counted: Self.counted(points))
        }
        awards = Self.awards(order, weeks: weeks)
    }

    /// The best 10 weeks by points; with ten or fewer, all of them.
    static func counted(_ points: [Double?]) -> [Bool] {
        let best = points.enumerated().compactMap { index, point in point.map { (index, $0) } }
            .sorted { $0.1 > $1.1 }.prefix(10).map(\.0)
        return points.indices.map { Set(best).contains($0) }
    }

    /// Most improved (the second half's mean over the first's), Every planned
    /// week (each week's whole plan trained) and Most weeks won.
    static func awards(_ members: [ResultMemberRecord], weeks: [ChallengeResultRecord]) -> [Award] {
        let half = weeks.count / 2
        var awards: [Award] = []
        if half > 0 {
            let gains = members.map { member in
                let points = weeks.map { $0.members.first { $0.athleteID == member.athleteID }?.score ?? 0 }
                let first = points.prefix(half).reduce(0, +) / Double(half)
                let second = points.suffix(weeks.count - half).reduce(0, +) / Double(weeks.count - half)
                return (member, second - first)
            }
            if let best = gains.map(\.1).max(), best > 0 {
                awards.append(
                    award("Most improved", "chart.line.uptrend.xyaxis", gains.filter { $0.1 == best }.map(\.0)))
            }
        }
        let every = members.filter { member in
            weeks.allSatisfy { week in
                guard let line = week.members.first(where: { $0.athleteID == member.athleteID }),
                    let trained = line.trained, let planned = line.planned, planned > 0
                else { return false }
                return trained >= planned
            }
        }
        if !every.isEmpty { awards.append(award("Every planned week", "checkmark.seal", every)) }
        let won = members.map { member in
            (
                member,
                weeks.count { week in week.members.contains { $0.athleteID == member.athleteID && $0.outcome != .lost }
                }
            )
        }
        if let most = won.map(\.1).max(), most > 0 {
            awards.append(award("Most weeks won", "medal", won.filter { $0.1 == most }.map(\.0)))
        }
        return awards
    }

    private static func award(_ name: String, _ symbol: String, _ members: [ResultMemberRecord]) -> Award {
        let names = members.map(Self.name)
        let who =
            names.count <= 1 ? names.first ?? "" : "\(names.dropLast().joined(separator: ", ")) and \(names.last ?? "")"
        return Award(name: name, symbol: symbol, who: who)
    }

    private static func name(_ member: ResultMemberRecord) -> String {
        member.me ? "You" : FriendsText.firstName(member.displayName)
    }
}
