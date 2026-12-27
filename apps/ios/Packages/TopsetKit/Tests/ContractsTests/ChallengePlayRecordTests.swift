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

    @Test("a go says how much and when it was done, to the second")
    func goes() throws {
        let at = Date(timeIntervalSince1970: 1_798_396_000.7)
        let add = try sent(.go(ChallengeGo(.add, amount: 20, at: at)))
        #expect(add["kind"] as? String == "add" && add["reps"] as? Int == 20 && add.count == 3)
        #expect(add["at"] as? String == "2026-12-27T18:26:40Z")
        let hang = try sent(.go(ChallengeGo(.hang, amount: 47, at: at)))
        #expect(hang["kind"] as? String == "hang" && hang["seconds"] as? Int == 47)
        #expect(try sent(.go(ChallengeGo(.deck, amount: 840, at: at)))["seconds"] as? Int == 840)
        let undo = try sent(.go(ChallengeGo(.add, amount: 20, at: at).undone))
        #expect(undo["kind"] as? String == "undo" && undo["at"] as? String == "2026-12-27T18:26:40Z" && undo.count == 2)
    }

    @Test("a hold is counted in seconds")
    func holds() {
        #expect(MatchMove.allCases.filter(\.isHeld) == [.plank, .wallSit])
    }

    @Test("the deck and whoever got there first read with the contract's keys")
    func feats() throws {
        let json = """
            {"id":"chl_1","kind":"push_ups","exercise_id":null,"starts_on":"2026-12-21","ends_on":"2026-12-27",
            "state":"running","invited_by":"ath_1","can_pause":true,"members":[],"target":100,"load_lb":135,
            "first":{"id":"ath_2","at":"2026-12-24T10:00:00.000Z"},
            "deck":[{"suit":"spades","rank":13,"reps":10}]}
            """
        let record = try WireFormat.decoder().decode(ChallengeRecord.self, from: Data(json.utf8))
        #expect(record.kind == .pushUps && record.target == 100 && record.loadLb == 135)
        #expect(record.first?.id == "ath_2")
        #expect(record.deck == [PlayingCardRecord(suit: .spades, rank: 13, reps: 10)])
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
