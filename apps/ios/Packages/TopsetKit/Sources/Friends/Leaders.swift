import Contracts
import DesignSystem
import Foundation
import Store

/// The leaderboard ready to draw: everyone ranked by trophies, weeks and new
/// bests, and each record with whoever holds it. Worked out once when the stored copy changes.
struct Leaders: Equatable {
    /// One lifter, with their own colour. Nil where they don't share it.
    struct Person: Identifiable, Equatable {
        let id: String
        let displayName: String
        let me: Bool
        let color: PlateColor
        /// The kind won most first.
        let trophies: [TrophyCountRecord]
        /// Challenges won.
        let won: Int
        /// Oldest first, this week last.
        let weeks: [Bool]?
        let bests: Int?

        /// "You", or their first name.
        var name: String { me ? String(localized: "You") : FriendsText.firstName(displayName) }
        var finished: Int? { weeks.map { $0.count { $0 } } }
    }

    /// Someone in their place: two level share one.
    struct Ranked: Identifiable, Equatable {
        let place: Int
        let person: Person
        let count: Int
        var id: String { person.id }

        /// The count of someone who has nothing in it yet.
        static let none = 0
        var hasNone: Bool { count == Self.none }
    }

    /// A new best and whose it is.
    struct Best: Identifiable, Equatable {
        let person: Person
        let record: FriendLeaderboardRecord.Best
        var id: String { record.id }
    }

    /// The lifter first, then friends by name.
    let people: [Person]
    let trophies: [Ranked]
    /// Whoever shares their days.
    let weeks: [Ranked]
    /// Whoever shares their strength.
    let bests: [Ranked]
    let records: [RecordBoard]
    /// Newest first.
    let latest: [Best]
    /// The months the weeks on it cover.
    let months: [QuarterWeeks.Month]

    var me: Person? { people.first(where: \.me) }
    /// Nobody has a trophy to rank yet, and someone holds a record.
    var opensOnRecords: Bool { LeaderGap(trophies) == .open && !records.isEmpty }
    /// The one that stands for them on the way in.
    var openingRecord: RecordBoard? { opensOnRecords ? RecordBoard.mostHeld(records).first : nil }
    func person(_ id: String) -> Person? { people.first { $0.id == id } }
    func record(_ id: String) -> RecordBoard? { records.first { $0.id == id } }

    /// - Parameters:
    ///   - own: the lifter's trophies as their challenges have them, which hear of a win first.
    ///   - colors: each person's colour by athlete id, the same as on every friends screen.
    init(
        _ record: FriendLeaderboardRecord, own: [TrophyCountRecord] = [], colors: [String: PlateColor],
        now: Date = .now
    ) {
        let ownCups = own.filter(\.kind.isCup)
        let people = record.people.enumerated().map { place, leader in
            let trophies =
                leader.me && Self.total(ownCups) > Self.total(leader.trophies) ? ownCups : leader.trophies
            return Person(
                id: leader.athleteID, displayName: leader.displayName, me: leader.me,
                color: colors[leader.athleteID] ?? PlateColor(place: place),
                trophies: trophies.sorted { $0.count > $1.count }, won: Self.total(trophies), weeks: leader.weeks,
                bests: leader.newBests)
        }
        self.people = people
        trophies = Self.ranked(people) { $0.won }
        weeks = Self.ranked(people) { $0.finished }
        bests = Self.ranked(people) { $0.bests }
        let byID = people.reduce(into: [String: Person]()) { $0[$1.id] = $1 }
        records = record.records.compactMap { RecordBoard($0, people: byID) }
        latest = record.bests.compactMap { best in byID[best.athleteID].map { Best(person: $0, record: best) } }
        months = QuarterWeeks.months(monday: FriendsWeek.monday(of: now))
    }

    /// What the phone last read; nil before it has, or without friends.
    init?(_ state: FriendsState?) {
        guard let state, state.hasFriends, let record = state.leaderboard, record.people.count > 1 else { return nil }
        self.init(
            record, own: state.challenges.trophies, colors: FriendsWeek.colors(state.tab.people))
    }

    private static func total(_ trophies: [TrophyCountRecord]) -> Int { trophies.reduce(0) { $0 + $1.count } }

    /// The most first; those level by the lifter first and then by name. Someone with no count isn't in it.
    static func ranked(_ people: [Person], by count: (Person) -> Int?) -> [Ranked] {
        // People come in the order those level keep.
        let counted = people.enumerated().compactMap { order, person in
            count(person).map { (order: order, person: person, count: $0) }
        }.sorted { ($1.count, $0.order) < ($0.count, $1.order) }
        return counted.map { entry in
            Ranked(
                place: 1 + counted.count { $0.count > entry.count }, person: entry.person, count: entry.count)
        }
    }
}
