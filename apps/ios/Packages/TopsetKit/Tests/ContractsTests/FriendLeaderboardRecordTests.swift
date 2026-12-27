import Foundation
import Testing

@testable import Contracts

@Suite("The leaderboard's record")
struct FriendLeaderboardRecordTests {
    private func leaderboard(bench: [(String, Double)], hidden: [String] = []) -> FriendLeaderboardRecord {
        FriendLeaderboardRecord(
            from: "2026-09-28",
            people: ["me", "jo", "ann"].map {
                .init(athleteID: $0, displayName: $0, me: $0 == "me", trophies: [], weeks: nil, newBests: nil)
            },
            records: [
                .init(
                    kind: .lift, exerciseID: "barbell-bench-press",
                    entries: bench.map { .init(athleteID: $0.0, value: $0.1) }, private: hidden)
            ], bests: [])
    }

    @Test("reads the server's answer")
    func decodes() throws {
        let json = """
            {"from": "2026-09-28",
             "people": [{"athlete_id": "me", "display_name": "Sam", "me": true,
                         "trophies": [{"kind": "week_won", "count": 2}], "weeks": [true, false], "new_bests": 3},
                        {"athlete_id": "jo", "display_name": "Jo", "me": false, "trophies": []}],
             "records": [{"kind": "fastest_mile", "entries": [{"athlete_id": "jo", "value": 402,
                          "local_date": "2026-12-20"}], "private": []}],
             "bests": []}
            """
        let read = try JSONDecoder().decode(FriendLeaderboardRecord.self, from: Data(json.utf8))
        #expect(read.people.first?.weeks == [true, false])
        #expect(read.people.last?.weeks == nil)
        #expect(read.records.first?.id == "fastest_mile")
    }

    @Test("a record is taken when the lifter beats what a friend held it with")
    func taken() {
        let before = leaderboard(bench: [("jo", 274), ("me", 267)])
        #expect(leaderboard(bench: [("me", 276), ("jo", 274)]).taken(since: before) == ["lift:barbell-bench-press"])
        // Level isn't theirs yet.
        #expect(leaderboard(bench: [("me", 274), ("jo", 274)]).taken(since: before).isEmpty)
        // They already had it.
        let mine = leaderboard(bench: [("me", 276), ("jo", 274)])
        #expect(leaderboard(bench: [("me", 280), ("jo", 274)]).taken(since: mine).isEmpty)
    }

    @Test("a friend who hides their weights, or whose best has aged out, has nothing taken from them")
    func faded() {
        let before = leaderboard(bench: [("jo", 274), ("me", 267)])
        #expect(leaderboard(bench: [("me", 267)], hidden: ["jo"]).taken(since: before).isEmpty)
        #expect(leaderboard(bench: [("me", 267), ("jo", 250)]).taken(since: before).isEmpty)
    }

    @Test("without a friend, their rows and any record only they held go")
    func without() {
        let left = leaderboard(bench: [("jo", 274)], hidden: ["ann"]).without("jo")
        #expect(left.people.map(\.athleteID) == ["me", "ann"])
        #expect(left.records.isEmpty)
        #expect(leaderboard(bench: [("me", 1)], hidden: ["jo"]).without("jo").records.first?.private.isEmpty == true)
    }
}
