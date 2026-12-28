import Foundation
import Testing

@testable import Contracts

@Suite("Automatic challenges from the server")
struct AutomaticChallengesRecordTests {
    private func read() throws -> AutomaticChallengesRecord {
        let json = """
            {"challenges":[
              {"kind":"miles","every":"week","on":true,"answered":true,"starts_on":"2026-12-21","friends":["ath_maya"],
               "now":{"from":"2026-12-21","to":"2026-12-27","standings":[
                 {"athlete_id":"ath_maya","display_name":"Maya","me":false,"place":1,"score":14810.5,"planned":null,"weeks_won":2},
                 {"athlete_id":"ath_me","display_name":"Sam","me":true,"place":null,"score":null,"planned":null,"weeks_won":0}]},
               "last":null},
              {"kind":"new_bests","every":"month","on":false,"answered":false,"starts_on":null,"friends":[],
               "now":null,"last":null}],
             "wins":[{"kind":"miles","month":"2026-11-01","weeks_won":3,"weeks":4,"score":null}]}
            """
        return try JSONDecoder().decode(AutomaticChallengesRecord.self, from: Data(json.utf8))
    }

    @Test("reads the standings, someone who hasn't trained yet and a month won")
    func reads() throws {
        let record = try read()
        #expect(record[.miles]?.now?.standings.map(\.place) == [1, nil])
        #expect(record[.newBests]?.answered == false)
        #expect(record.wins.first?.id == "automatic:miles:2026-11-01")
        #expect(record.wins.first?.kind.trophy == .milesWon)
    }

    @Test("forgets someone who is no longer a friend everywhere they were")
    func without() throws {
        let record = try read().without("ath_maya")
        #expect(record[.miles]?.friends.isEmpty == true)
        #expect(record[.miles]?.now?.standings.map(\.athleteID) == ["ath_me"])
    }

    @Test("before the first read all five are off and ask nothing")
    func off() {
        #expect(AutomaticChallengesRecord.off.challenges.count == 5)
        #expect(AutomaticChallengesRecord.off.challenges.allSatisfy { !$0.on && $0.answered })
    }
}
