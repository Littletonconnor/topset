import Foundation
import Testing

@testable import Contracts
@testable import Friends

/// People and a leaderboard to rank, for every test of it.
enum LeaderboardSample {
    static func leader(
        _ name: String, won: Int = 0, weeks: [Bool]? = [true, true], bests: Int? = 0
    ) -> FriendLeaderboardRecord.Leader {
        .init(
            athleteID: name, displayName: "\(name) Lee", me: name == "Sam",
            trophies: won == 0 ? [] : [TrophyCountRecord(kind: .weekWon, count: won)], weeks: weeks, newBests: bests)
    }

    static func record(
        _ kind: FriendLeaderboardRecord.RecordKind, _ entries: [(String, Double)], exerciseID: String? = nil,
        hidden: [String] = []
    ) -> FriendLeaderboardRecord.Record {
        .init(
            kind: kind, exerciseID: exerciseID, entries: entries.map { .init(athleteID: $0.0, value: $0.1) },
            private: hidden)
    }

    static func leaders(
        _ people: [FriendLeaderboardRecord.Leader], records: [FriendLeaderboardRecord.Record] = [],
        bests: [FriendLeaderboardRecord.Best] = [], own: [TrophyCountRecord] = []
    ) -> Leaders {
        Leaders(
            FriendLeaderboardRecord(from: "2026-09-28", people: people, records: records, bests: bests), own: own,
            colors: [:], now: Date(timeIntervalSince1970: 1_798_300_000))
    }

    /// One record's board, with these lifters and figures.
    static func board(
        _ kind: FriendLeaderboardRecord.RecordKind, _ entries: [(String, Double)], exerciseID: String? = nil,
        hidden: [String] = []
    ) throws -> RecordBoard {
        let names = Set(entries.map(\.0) + hidden + ["Sam"]).sorted()
        let leaders = leaders(
            names.map { leader($0) }, records: [record(kind, entries, exerciseID: exerciseID, hidden: hidden)])
        return try #require(leaders.records.first)
    }
}

@Suite("Leaders")
struct LeadersTests {
    private typealias Sample = LeaderboardSample

    @Test("ranks by challenges won, and two level share a place with the lifter named first")
    func ranked() {
        let leaders = Sample.leaders([
            Sample.leader("Sam", won: 2), Sample.leader("Jo", won: 2), Sample.leader("Maya", won: 3),
            Sample.leader("Riley"),
        ])
        #expect(leaders.trophies.map(\.id) == ["Maya", "Sam", "Jo", "Riley"])
        #expect(leaders.trophies.map(\.place) == [1, 2, 2, 4])
    }

    @Test("leaves out whoever keeps days or strength private")
    func hidden() {
        let leaders = Sample.leaders([
            Sample.leader("Sam", weeks: [true, false], bests: 1), Sample.leader("Jo", weeks: nil, bests: nil),
        ])
        #expect(leaders.weeks.map(\.id) == ["Sam"])
        #expect(leaders.weeks.first?.count == 1)
        #expect(leaders.bests.map(\.id) == ["Sam"])
        #expect(leaders.trophies.count == 2)
    }

    @Test("counts a cup the phone heard of before the leaderboard did, and never a plan kept")
    func own() {
        let people = [Sample.leader("Sam", won: 1), Sample.leader("Jo")]
        let newer = [TrophyCountRecord(kind: .weekWon, count: 2), TrophyCountRecord(kind: .planKept, count: 9)]
        #expect(Sample.leaders(people, own: newer).me?.won == 2)
        #expect(Sample.leaders(people, own: [TrophyCountRecord(kind: .planKept, count: 9)]).me?.won == 1)
    }

    @Test("opens on the records only while nobody has a trophy, the lifter's own first")
    func opening() {
        let records = [
            Sample.record(.pullUps, [("Jo", 14), ("Sam", 11)]), Sample.record(.fastestMile, [("Sam", 402)]),
        ]
        let none = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo")], records: records)
        #expect(LeaderboardScreen.first(none) == .records)
        #expect(none.openingRecord?.kind == .fastestMile)
        let won = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo", won: 1)], records: records)
        #expect(LeaderboardScreen.first(won) == .trophies)
        #expect(won.openingRecord == nil)
        let empty = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo")])
        #expect(LeaderboardScreen.first(empty) == .trophies)
    }

    @Test("a new best from someone no longer on it is dropped")
    func latest() {
        let best = { (who: String) in
            FriendLeaderboardRecord.Best(
                athleteID: who, exerciseID: "deadlift", localDate: "2026-12-20", e1rmLb: 300, wasLb: 290)
        }
        let leaders = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo")], bests: [best("Jo"), best("Ann")])
        #expect(leaders.latest.map(\.person.id) == ["Jo"])
    }
}
