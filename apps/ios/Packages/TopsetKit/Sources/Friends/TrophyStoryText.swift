import Contracts
import Foundation

/// What one trophy's sheet says: how many times it was won, then one row per
/// time from the results still on the phone, newest first, each with who it was against and the day.
struct TrophyStoryText: Equatable {
    struct Win: Identifiable, Equatable {
        /// The result's id, to open its page.
        let id: String
        /// "Dec 20", the day it ended.
        let day: String
        /// "Beat Alex", "With Maya and Jo" for one won together, or for a trophy given along the way the challenge it came from.
        let what: String
        /// The first friend in it, for their face.
        let friend: ResultMemberRecord?
        /// It has a page of its own; a month won in a challenge that starts itself doesn't.
        var opens = true
    }

    let title: String
    /// "Won twice", "Earned 5 times".
    let line: String
    let wins: [Win]

    init(
        kind: TrophyKind, count: Int, past: [ChallengeResultRecord], months: [AutomaticChallengesRecord.Win] = [],
        calendar: Calendar = .current
    ) {
        title = kind.shortName
        let results = past.filter { $0.trophies.contains(kind) }.sorted { $0.to > $1.to }.map { result in
            Win(
                id: result.id, day: FriendsText.day(result.to, calendar: calendar), what: Self.what(result, kind),
                friend: result.members.first { !$0.me })
        }
        // The months come first: each is the best of several weeks.
        wins =
            months.filter { $0.kind.trophy == kind }.map {
                Win(id: $0.id, day: AutomaticText.how($0), what: AutomaticText.title($0), friend: nil, opens: false)
            } + results
        line = Self.line(kind, count)
    }

    /// "Won twice", or "Earned 5 times" for one given along the way.
    static func line(_ kind: TrophyKind, _ count: Int) -> String { kind.isCup ? won(count) : earned(count) }

    private static func won(_ count: Int) -> String {
        if count == 2 { return String(localized: "Won twice") }
        return count == 1 ? String(localized: "Won once") : String(localized: "Won \(count) times")
    }

    private static func earned(_ count: Int) -> String {
        if count == 2 { return String(localized: "Earned twice") }
        return count == 1 ? String(localized: "Earned once") : String(localized: "Earned \(count) times")
    }

    private static func what(_ result: ChallengeResultRecord, _ kind: TrophyKind) -> String {
        guard kind.isCup, let race = Race.Kind(result.kind) else { return ChallengeText.what(result) }
        let names = RaceText.who(result.members.filter { !$0.me }.map { FriendsText.firstName($0.displayName) })
        return race.isTogether ? String(localized: "With \(names)") : String(localized: "Beat \(names)")
    }
}
