import Contracts
import Foundation
import Store

/// What Past challenges shows: what the lifter won, then every result under the month it ended, newest first.
struct PastRaces: Equatable {
    /// The challenges that ended in one month.
    struct Month: Identifiable, Equatable {
        /// "2026-12".
        let id: String
        /// "December 2026".
        let name: String
        /// "You won 1 of 3"; nil for one result, which says it itself.
        let tally: String?
        let rows: [Row]

        init(id: String, name: String, results: [ChallengeResultRecord]) {
            self.id = id
            self.name = name
            rows = results.map(Row.init)
            tally =
                results.count > 1
                ? String(localized: "You won \(results.count { $0.outcome == .won }) of \(results.count)") : nil
        }
    }

    /// One result, its words already made so that scrolling only draws them.
    struct Row: Identifiable, Equatable {
        let id: String
        /// Nil for a challenge this build doesn't know the cup of.
        let kind: TrophyKind?
        let isWon: Bool
        /// "Riley won Tug of war".
        let title: String
        let scores: [ChallengeText.Score]

        init(_ result: ChallengeResultRecord) {
            id = result.id
            kind = Race.Kind(result.kind).flatMap(TrophyKind.init)
            isWon = result.outcome == .won
            title = ChallengeText.outcome(result)
            scores = ChallengeText.scores(result)
        }
    }

    /// A kind of challenge won and how many times, the most first.
    let cups: [TrophyCountRecord]
    /// A plan kept and a rematch won, given along the way.
    let extras: [TrophyCountRecord]
    let months: [Month]
    /// Every challenge won.
    let won: Int
    /// "challenges won", or "of 5 won" against one friend.
    let wonLine: String

    static let empty = PastRaces(.empty)

    /// Everything the lifter has won, and the last year's results.
    init(_ challenges: ChallengesRecord) {
        self.init(
            trophies: challenges.trophies, past: challenges.past,
            line: Self.wonLine)
    }

    /// Only the ones between the lifter and one friend, and the cups from those.
    init(_ challenges: ChallengesRecord, with friendID: String) {
        let past = challenges.past.filter { $0.isBetween(friendID) }
        let won = past.filter { $0.outcome == .won }.compactMap { Race.Kind($0.kind).flatMap(TrophyKind.init) }
        let counts = Dictionary(grouping: won) { $0 }.map { TrophyCountRecord(kind: $0.key, count: $0.value.count) }
        self.init(
            trophies: counts, past: past,
            line: { past.count == 1 ? Self.wonLine($0) : String(localized: "of \(past.count) won") })
    }

    private init(trophies: [TrophyCountRecord], past: [ChallengeResultRecord], line: (Int) -> String) {
        let ordered = ChallengeText.trophyOrder.compactMap { kind in trophies.first { $0.kind == kind } }
        cups = ordered.filter(\.kind.isCup).enumerated()
            .sorted { ($1.element.count, $0.offset) < ($0.element.count, $1.offset) }.map(\.element)
        extras = ordered.filter { !$0.kind.isCup }
        months = Self.months(past)
        won = cups.reduce(0) { $0 + $1.count }
        wonLine = line(won)
    }

    private static func wonLine(_ won: Int) -> String {
        won == 1 ? String(localized: "challenge won") : String(localized: "challenges won")
    }

    /// Grouped by the month they ended, read off the date string, in the order the server sent them.
    private static func months(_ past: [ChallengeResultRecord]) -> [Month] {
        var groups: [(key: String, results: [ChallengeResultRecord])] = []
        for result in past {
            let key = String(result.to.prefix(7))
            if groups.last?.key == key {
                groups[groups.count - 1].results.append(result)
            } else {
                groups.append((key, [result]))
            }
        }
        return groups.map { key, results in
            let day = results.first.flatMap { LocalDate.date(from: $0.to) }
            return Month(
                id: key, name: day.map { $0.formatted(.dateTime.month(.wide).year()) } ?? key, results: results)
        }
    }
}

extension ChallengeResultRecord {
    /// Whether it was just the lifter and this friend, which is what their page counts.
    func isBetween(_ friendID: String) -> Bool {
        !several && members.count == 2 && members.contains { $0.athleteID == friendID }
    }
}
