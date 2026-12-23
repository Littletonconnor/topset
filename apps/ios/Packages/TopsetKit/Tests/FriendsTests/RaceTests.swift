import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Races")
struct RaceTests {
    private let monday = "2026-12-21"

    private func member(
        _ id: String, _ state: ChallengeMemberRecord.State = .joined, days: (Int, Int)? = nil, metres: Double? = nil
    ) -> ChallengeMemberRecord {
        var member = ChallengeMemberRecord(
            athleteID: id, displayName: id == "me" ? "Sam" : "Riley Chen", me: id == "me", state: state, score: nil,
            gainPct: nil, level: nil, trained: days?.0, planned: days?.1)
        member.metres = metres
        return member
    }

    private func race(
        _ kind: ChallengeKind = .week, from: String = "2026-12-21", own: OwnWeek = OwnWeek(),
        _ members: [ChallengeMemberRecord]
    ) -> Race? {
        let waiting = members.contains { $0.state == .invited }
        let tab = FriendsTabRecord(
            people: [
                FriendRecord(
                    athleteID: "me", displayName: "Sam", me: true, friendsSince: nil,
                    week: FriendWeekRecord(trained: 0, planned: 3)),
                FriendRecord(
                    athleteID: "r", displayName: "Riley Chen", me: false, friendsSince: .distantPast,
                    week: FriendWeekRecord(trained: 1, planned: 4)),
            ], latest: [],
            week: WeekTogetherRecord(
                from: monday, planned: 7, plates: [.init(athleteID: "r", localDate: monday, newBest: true)],
                distances: []),
            strength: [])
        let challenge = ChallengeRecord(
            id: "chl_1", kind: kind, exerciseID: nil, startsOn: from, endsOn: "2026-12-27",
            state: waiting ? .invited : .running,
            invitedBy: "r", canPause: true, members: members)
        return Race(challenge, week: FriendsWeek(tab: tab, own: own, monday: monday))
    }

    @Test("each bar is that person's own plan, and the lifter's newest workout shows before the server has it")
    func bars() throws {
        let race = try #require(
            race(
                own: OwnWeek(days: ["2026-12-22"]),
                [member("me", days: (0, 3)), member("r", days: (1, 4))]))
        #expect(race.stage == .on)
        #expect(race.me.done == 1 && race.me.planned == 3)
        #expect(race.friend.done == 1 && race.friend.planned == 4)
        #expect(race.friend.plates.map(\.gold) == [true])
    }

    @Test("an invite waits on whoever hasn't answered")
    func stages() {
        #expect(race([member("me", .invited), member("r")])?.stage == .asked)
        #expect(race([member("me"), member("r", .invited)])?.stage == .sent)
    }

    @Test("next week's race starts with empty bars")
    func nextWeek() {
        let race = race(from: "2026-12-28", [member("me"), member("r")])
        #expect(race?.friend.done == 0)
    }

    @Test("walks and runs come from the server, and the other kinds of challenge are not races")
    func kinds() {
        #expect(race(.miles, [member("me", metres: 1000), member("r", metres: 5000)])?.friend.metres == 5000)
        for kind in ChallengeKind.allCases where kind != .week && kind != .miles {
            #expect(race(kind, [member("me"), member("r")]) == nil)
        }
    }
}
