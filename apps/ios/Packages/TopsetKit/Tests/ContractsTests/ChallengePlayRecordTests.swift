import Foundation
import Testing

@testable import Contracts

@Suite("Plays in a game")
struct ChallengePlayRecordTests {
    private func sent(_ play: ChallengePlayRecord) throws -> [String: Any] {
        try #require(
            try JSONSerialization.jsonObject(with: try WireFormat.encoder().encode(play)) as? [String: Any])
    }

    @Test("each play sends its kind and only what it needs")
    func plays() throws {
        let toss = try sent(.toss(to: "ath_2"))
        #expect(toss["kind"] as? String == "throw" && toss["to"] as? String == "ath_2" && toss.count == 2)
        let call = try sent(.call(round: 3, move: .pushUp, amount: 20))
        #expect(call["kind"] as? String == "call" && call["move"] as? String == "push-up")
        #expect(call["round"] as? Int == 3 && call["amount"] as? Int == 20)
        #expect(try sent(.match(round: 3))["kind"] as? String == "match")
        #expect(try sent(.letter(round: 3))["kind"] as? String == "letter")
    }

    @Test("a hold is counted in seconds")
    func holds() {
        #expect(MatchMove.allCases.filter(\.isHeld) == [.plank, .wallSit])
    }

    @Test("a running game reads where it stands")
    func games() throws {
        let json = """
            {"id":"chl_1","kind":"ball","exercise_id":null,"starts_on":"2026-12-21","ends_on":"2026-12-27",
            "state":"running","invited_by":"ath_1","can_pause":true,"playing_for":"Coffee","members":[],
            "ball":{"holder_id":"ath_1","from_id":null,"since":"2026-12-24T10:00:00.000Z","can_throw":true,
            "to_ids":["ath_2"]}}
            """
        let record = try WireFormat.decoder().decode(ChallengeRecord.self, from: Data(json.utf8))
        #expect(record.playingFor == "Coffee" && record.ball?.canThrow == true && record.ball?.toIDs == ["ath_2"])
    }
}
