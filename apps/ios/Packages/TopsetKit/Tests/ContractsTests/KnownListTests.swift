import Foundation
import Testing

@testable import Contracts

@Suite("Lists from a newer server")
struct KnownListTests {
    private func challenge(_ id: String, kind: String) -> String {
        """
        {"id":"\(id)","kind":"\(kind)","exercise_id":null,"starts_on":"2026-12-21","ends_on":"2026-12-27",
         "state":"running","invited_by":"ath_a","can_pause":false,"members":[]}
        """
    }

    private func result(_ kind: String) -> String {
        """
        {"challenge_id":"chl_1","kind":"\(kind)","exercise_id":null,"from":"2026-12-14","to":"2026-12-20",
         "outcome":"won","trophies":["week_won","handstand_won"],"members":[]}
        """
    }

    private func read<Record: Decodable>(_ type: Record.Type, _ json: String) throws -> (Record, skipped: Int) {
        let decoder = WireFormat.decoder()
        let skipped = SkippedCount()
        decoder.userInfo[try #require(SkippedCount.key)] = skipped
        return (try decoder.decode(type, from: Data(json.utf8)), skipped.value)
    }

    @Test("a challenge and a trophy of a new kind are left out and counted, and the rest stay")
    func challenges() throws {
        let json = """
            {"invites":[\(challenge("chl_2", kind: "handstand"))],
             "running":[\(challenge("chl_3", kind: "handstand")),\(challenge("chl_4", kind: "week"))],
             "past":[\(result("week")),\(result("handstand"))],
             "trophies":[{"kind":"handstand_won","count":1},{"kind":"week_won","count":2}]}
            """
        let (record, skipped) = try read(ChallengesRecord.self, json)
        #expect(record.invites.isEmpty)
        #expect(record.running.map(\.id) == ["chl_4"])
        #expect(record.past.map(\.trophies) == [[.weekWon]])
        #expect(record.trophies.map(\.kind) == [.weekWon])
        #expect(skipped == 5)
    }

    @Test("what the phone kept reads back whole")
    func keeps() throws {
        let json = #"{"invites":[],"running":[\#(challenge("chl_4", kind: "week"))],"past":[],"trophies":[]}"#
        let (record, _) = try read(ChallengesRecord.self, json)
        let kept = try WireFormat.decoder().decode(
            ChallengesRecord.self, from: try WireFormat.encoder().encode(record))
        #expect(kept == record)
    }

    @Test("a new kind of challenge that starts itself, record or award hides no other")
    func friends() throws {
        let automatic = """
            {"challenges":[{"kind":"steps","every":"week","on":true,"answered":true,"friends":[]},
             {"kind":"miles","every":"week","on":true,"answered":true,"friends":[]}],
             "wins":[{"kind":"steps","month":"2026-11-01"}]}
            """
        let (challenges, _) = try read(AutomaticChallengesRecord.self, automatic)
        #expect(challenges.challenges.map(\.kind) == [.miles] && challenges.wins.isEmpty)
        let board = """
            {"from":"2026-09-28","people":[{"athlete_id":"ath_a","display_name":"Alex","me":true,
             "trophies":[{"kind":"handstand_won","count":1}],"weeks":null,"new_bests":null}],
             "records":[{"kind":"handstand","exercise_id":null,"entries":[],"private":[]}],"bests":[]}
            """
        let (leaders, skipped) = try read(FriendLeaderboardRecord.self, board)
        #expect(leaders.people.count == 1 && leaders.records.isEmpty && skipped == 2)
        let month = #"{"month":"2026-11","people":[],"awards":[{"kind":"handstand","athlete_id":"ath_a"}]}"#
        #expect(try read(FriendsMonthRecord.self, month).0.awards.isEmpty)
    }

    @Test("an answer that isn't a list still fails")
    func broken() {
        let json = #"{"invites":7,"running":[],"past":[],"trophies":[]}"#
        #expect(throws: DecodingError.self) { try read(ChallengesRecord.self, json) }
    }
}
