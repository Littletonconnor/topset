import Foundation
import Testing

@testable import Contracts

@Suite("Friend records")
struct FriendRecordTests {
    @Test("the Friends tab reads with the contract's keys and keeps what a friend hides as nil")
    func tab() throws {
        let json = """
            {"people":[{"athlete_id":"ath_1","display_name":"Ana","me":true,"friends_since":null,
            "week":{"trained":2,"planned":4}},{"athlete_id":"ath_2","display_name":"Ben","me":false,
            "friends_since":"2026-12-19T18:00:00.000Z","week":null}],
            "latest":[{"session_id":"ses_1","athlete_id":"ath_2","display_name":"Ben","name":"Push",
            "local_date":"2026-12-18","minutes":52,"lifts":[{"exercise_id":"back-squat","top_set":null,
            "new_best":true}],"cheered_by":[{"athlete_id":"ath_1","display_name":"Ana"}],"cheered":true}],
            "strength":[{"exercise_id":"back-squat","rows":[{"athlete_id":"ath_2","display_name":"Ben",
            "me":false,"level":"intermediate","gain_pct":6.5}]}]}
            """
        let tab = try WireFormat.decoder().decode(FriendsTabRecord.self, from: Data(json.utf8))
        #expect(tab.people.map(\.displayName) == ["Ana", "Ben"])
        #expect(tab.people[0].week == FriendWeekRecord(trained: 2, planned: 4))
        #expect(tab.people[1].week == nil)
        #expect(tab.people[1].friendsSince != nil)
        #expect(tab.latest.first?.lifts.first?.newBest == true)
        #expect(tab.latest.first?.cheeredBy == [CheererRecord(athleteID: "ath_1", displayName: "Ana")])
        #expect(tab.strength.first?.rows.first?.gainPct == 6.5)
        let again = try WireFormat.decoder().decode(
            FriendsTabRecord.self, from: try WireFormat.encoder().encode(tab))
        #expect(again == tab)
    }

    @Test("a report sends its id and reason")
    func report() throws {
        let record = FriendReportRecord(id: "frp_01JF0A6N8Q4Y3V2W1X0Z9B8C7D", reason: .spam)
        let json = String(decoding: try WireFormat.encoder().encode(record), as: UTF8.self)
        #expect(json == #"{"id":"frp_01JF0A6N8Q4Y3V2W1X0Z9B8C7D","reason":"spam"}"#)
    }
}
