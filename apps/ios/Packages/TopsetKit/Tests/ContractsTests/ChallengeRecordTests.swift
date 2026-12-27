import Foundation
import Testing

@testable import Contracts

@Suite("Challenge records")
struct ChallengeRecordTests {
    @Test("challenges read with the contract's keys and survive the phone's copy")
    func challenges() throws {
        let json = """
            {"invites":[],"running":[{"id":"chl_1","kind":"duel","exercise_id":"back-squat",
            "starts_on":"2026-12-15","ends_on":"2027-01-11","state":"running","invited_by":"ath_1",
            "can_pause":true,"members":[{"athlete_id":"ath_1","display_name":"Ana","me":true,"state":"joined",
            "score":2.1,"gain_pct":1.9,"level":"advanced","trained":null,"planned":null}]}],
            "past":[{"challenge_id":"chl_0","kind":"league_week","exercise_id":null,"from":"2026-12-07",
            "to":"2026-12-13","outcome":"tied","trophies":["league_week"],"members":[{"athlete_id":"ath_2",
            "display_name":"Ben","me":false,"score":300,"gain_pct":null,"outcome":"tied"}]}],
            "trophies":[{"kind":"week_won","count":3}]}
            """
        let record = try WireFormat.decoder().decode(ChallengesRecord.self, from: Data(json.utf8))
        #expect(record.running.first?.kind == .duel)
        #expect(record.running.first?.members.first?.level == "advanced")
        #expect(record.running.first?.members.first?.baton == false, "a copy saved before relays still reads")
        #expect(record.running.first?.answerBy == nil, "a copy saved before one waited for everyone still reads")
        #expect(record.past.first?.kind == .leagueWeek)
        #expect(record.running.first?.several == false, "a copy saved before several friends still reads")
        #expect(record.past.first?.id == "chl_0:league_week:2026-12-07")
        #expect(record.trophies == [TrophyCountRecord(kind: .weekWon, count: 3)])
        let again = try WireFormat.decoder().decode(
            ChallengesRecord.self, from: try WireFormat.encoder().encode(record))
        #expect(again == record)
    }

    @Test("a new challenge sends every key, the empty ones as null")
    func spec() throws {
        let spec = ChallengeSpecRecord(id: "chl_1", kind: .week, friendIDs: ["ath_2"], starts: .now)
        let sent = try JSONSerialization.jsonObject(with: try WireFormat.encoder().encode(spec)) as? [String: Any]
        #expect(
            sent?.keys.sorted() == [
                "ends_on", "even", "exercise_id", "friend_ids", "goal_m", "head_start", "id", "kind", "load_lb",
                "playing_for", "rematch_of", "starts", "starts_on", "target", "weeks",
            ])
        #expect(sent?["weeks"] is NSNull)
    }

    @Test("a friend's page saved before challenges still reads")
    func oldPage() throws {
        let json = """
            {"friend":{"athlete_id":"ath_2","display_name":"Ben","me":false,"friends_since":null,"week":null},
            "last_month_days":null,"lifts":[],"workouts":[]}
            """
        let page = try WireFormat.decoder().decode(FriendPageRecord.self, from: Data(json.utf8))
        #expect(page.record == nil)
        #expect(page.trophies == nil)
    }
}
