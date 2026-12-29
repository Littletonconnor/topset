import Foundation
import Testing

@testable import Contracts

@Suite("Friend lift records")
struct FriendLiftsRecordTests {
    @Test("a friend's lift reads with the contract's keys, and hidden weights stay nil")
    func lifts() throws {
        let json = """
            {"exercise_id":"back-squat","friends":[
            {"athlete_id":"ath_2","display_name":"Ben","weights":false,"level":"novice","gain_pct":6.5,"times":4,
            "days":[{"local_date":"2026-12-18","gain_pct":0,"e1rm_lb":null,"top_set":null}]},
            {"athlete_id":"ath_3","display_name":"Ana","weights":true,"level":null,"gain_pct":null,"times":0,
            "days":[{"local_date":"2026-11-01","gain_pct":0,"e1rm_lb":245.5,
            "top_set":{"load_lb":205,"reps":6,"rpe":null}}]}]}
            """
        let lifts = try WireFormat.decoder().decode(FriendLiftsRecord.self, from: Data(json.utf8))
        #expect(lifts.exerciseID == "back-squat")
        #expect(lifts.friends[0].days[0].e1rmLb == nil)
        #expect(lifts.friends[1].days[0].topSet?.loadLb == 205)
        let again = try WireFormat.decoder().decode(
            FriendLiftsRecord.self, from: try WireFormat.encoder().encode(lifts))
        #expect(again == lifts)
    }

    @Test("an answer about one friend leaves the others the phone has, and takes a friend with nothing off it")
    func merges() {
        let history = { (id: String, times: Int) in
            FriendLiftHistoryRecord(
                athleteID: id, displayName: id, weights: false, level: nil, gainPct: nil, times: times, days: [])
        }
        let stored = FriendLiftsRecord(exerciseID: "back-squat", friends: [history("ben", 1), history("ana", 2)])
        let answer = FriendLiftsRecord(exerciseID: "back-squat", friends: [history("ana", 3)])
        #expect(answer.replacing("ana", in: stored).friends.map(\.times) == [3, 1])
        #expect(answer.replacing("ana", in: nil) == answer)
        let gone = FriendLiftsRecord(exerciseID: "back-squat", friends: [])
        #expect(gone.replacing("ana", in: stored).friends.map(\.athleteID) == ["ben"])
    }

    @Test("a friend saved before lifts reads with none, and one with lifts keeps them")
    func people() throws {
        let before = #"{"athlete_id":"ath_2","display_name":"Ben","me":false,"friends_since":null,"week":null}"#
        let now = #"{"athlete_id":"ath_2","display_name":"Ben","me":false,"week":null,"lifts":["back-squat"]}"#
        let decoder = WireFormat.decoder()
        #expect(try decoder.decode(FriendRecord.self, from: Data(before.utf8)).lifts.isEmpty)
        #expect(try decoder.decode(FriendRecord.self, from: Data(now.utf8)).lifts == ["back-squat"])
    }
}
