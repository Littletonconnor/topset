import Foundation
import Testing

@testable import Contracts
@testable import Store

@Suite("A challenge result coming in")
struct ChallengeArrivalTests {
    private func result(
        _ kind: ChallengeResultRecord.Kind, to: String, challengeID: String = "chl_1", others: [String] = ["Alex Kim"]
    ) -> ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: challengeID, kind: kind, exerciseID: nil, from: "2026-12-14", to: to, outcome: .won,
            trophies: [],
            members: [ResultMemberRecord(athleteID: "ath_me", displayName: "Sam", me: true, score: 1, outcome: .won)]
                + others.map {
                    ResultMemberRecord(athleteID: "ath_\($0)", displayName: $0, me: false, score: 0, outcome: .lost)
                })
    }

    private func record(_ past: [ChallengeResultRecord]) -> ChallengesRecord {
        ChallengesRecord(invites: [], running: [], past: past, trophies: [])
    }

    @Test("names a challenge by the friend, or by how many, and an older group's by its kind")
    func titles() {
        #expect(ChallengeArrival.title(result(.week, to: "2026-12-20")) == "Your challenge with Alex is over")
        #expect(ChallengeArrival.title(result(.miles, to: "2026-12-20")) == "Your challenge with Alex is over")
        #expect(
            ChallengeArrival.title(result(.week, to: "2026-12-20", others: ["Alex", "Riley", "Jo"]))
                == "Your challenge with 3 friends is over")
        #expect(
            ChallengeArrival.title(result(.leagueWeek, to: "2026-12-20", others: ["Alex", "Riley"]))
                == "This week of your 12-week race is over")
    }

    @Test("only a fresh result the phone did not have and nobody opened is news, the newest one")
    func news() {
        let old = result(.week, to: "2026-12-13", challengeID: "chl_old")
        let fresh = result(.week, to: "2026-12-20")
        let older = result(.leagueWeek, to: "2026-12-19", challengeID: "chl_2")
        let now = record([fresh, older, old])
        #expect(ChallengeArrival.news(now, old: record([old]), seen: [], today: "2026-12-21") == fresh)
        #expect(ChallengeArrival.news(now, old: record([old]), seen: [fresh.id], today: "2026-12-21") == older)
        #expect(ChallengeArrival.news(now, old: record([fresh, older, old]), seen: [], today: "2026-12-21") == nil)
        #expect(ChallengeArrival.news(now, old: record([old]), seen: [], today: "2026-12-30") == nil)
    }

    @Test("a first sync or a restore says nothing")
    func firstSync() {
        let now = record([result(.week, to: "2026-12-20")])
        #expect(ChallengeArrival.news(now, old: nil, seen: [], today: "2026-12-21") == nil)
    }
}
