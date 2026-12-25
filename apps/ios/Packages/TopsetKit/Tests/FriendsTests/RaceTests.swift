import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Challenges between two")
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
        _ kind: ChallengeKind = .week, on days: (first: String, last: String) = ("2026-12-21", "2026-12-27"),
        own: OwnWeek = OwnWeek(),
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
            id: "chl_1", kind: kind, exerciseID: nil, startsOn: days.first, endsOn: days.last,
            state: waiting ? .invited : .running,
            invitedBy: "r", canPause: true, members: members)
        return Race(challenge, week: FriendsWeek(tab: tab, own: own, monday: monday))
    }

    @Test("the gap is a share of the climb, or of the longer way walked, and 0 when level")
    func gap() throws {
        let bars = try #require(race(.week, [member("me", days: (0, 3)), member("r", days: (1, 4))]))
        #expect(bars.gap == 0.25)
        let trail = try #require(race(.miles, [member("me", metres: 3_000), member("r", metres: 4_000)]))
        #expect(trail.gap == 0.25)
        let start = try #require(race(.miles, [member("me", metres: 0), member("r", metres: 0)]))
        #expect(start.gap == 0)
    }

    @Test("each climb is that person's own plan, and the lifter's newest workout shows before the server has it")
    func bars() throws {
        let race = try #require(
            race(
                own: OwnWeek(days: ["2026-12-22"]),
                [member("me", days: (0, 3)), member("r", days: (1, 4))]))
        #expect(race.stage == .on)
        #expect(race.me.done == 1 && race.me.planned == 3)
        #expect(race.friend.done == 1 && race.friend.planned == 4)
    }

    @Test("the lifter's plan is the one their program shows, when a day was added since it began")
    func grownPlan() throws {
        let members = [member("me", days: (2, 3)), member("r", days: (1, 4))]
        #expect(race(own: OwnWeek(planned: 4), members)?.me.planned == 4)
        #expect(race(own: OwnWeek(planned: 2), members)?.me.planned == 3)
        #expect(race(own: OwnWeek(planned: 6), members)?.friend.planned == 4)
    }

    @Test("an invite waits on whoever hasn't answered")
    func stages() {
        #expect(race(.week, [member("me", .invited), member("r")])?.stage == .asked)
        #expect(race(.week, [member("me"), member("r", .invited)])?.stage == .sent)
    }

    @Test("next week's starts at the foot")
    func nextWeek() {
        let race = race(on: ("2026-12-28", "2027-01-03"), [member("me"), member("r")])
        #expect(race?.friend.done == 0)
    }

    @Test("on picked days the lifter's newest training shows before the server has it, and only from those days")
    func pickedDays() throws {
        let own = OwnWeek(
            days: ["2026-12-21", "2026-12-23"], sets: 30, metres: 9000,
            log: [
                "2026-12-21": .init(sets: 14, metres: 5000, lifted: true),
                "2026-12-23": .init(sets: 16, metres: 4000, cardioSeconds: 1800, lifted: true),
            ], since: monday)
        var (me, friend) = (member("me", days: (0, 3)), member("r", days: (0, 4)))
        (me.sets, me.plannedSets, friend.sets, friend.plannedSets) = (0, 40, 0, 40)
        let climb = try #require(race(on: ("2026-12-22", "2026-12-28"), own: own, [me, friend]))
        #expect(climb.me.done == 1 && climb.me.sets?.done == 16)
        #expect(climb.friend.done == 0, "this week's plates aren't in it")
        let walk = race(.miles, on: ("2026-12-22", "2026-12-28"), own: own, [member("me"), member("r")])
        #expect(walk?.me.metres == 4000)
        let earlier = race(
            .miles, on: ("2026-12-20", "2026-12-26"), own: own, [member("me", metres: 700), member("r")])
        #expect(earlier?.me.metres == 700, "the phone hasn't read back that far")
    }

    @Test("walks and runs come from the server, and kinds that aren't between two are left out")
    func kinds() {
        #expect(race(.miles, [member("me", metres: 1000), member("r", metres: 5000)])?.friend.metres == 5000)
        for kind in ChallengeKind.allCases where ![.week, .duel, .miles, .minutes].contains(kind) {
            #expect(race(kind, [member("me"), member("r")]) == nil)
        }
    }

    @Test("all cardio is minutes from the server, or from the phone when it has more")
    func minutes() throws {
        var (me, friend) = (member("me"), member("r"))
        (me.score, friend.score) = (45, 60)
        let race = try #require(race(.minutes, [me, friend]))
        #expect(race.me.minutes == 45 && race.friend.minutes == 60)
        #expect(race.gap == 0.25)
        #expect(self.race(.minutes, own: OwnWeek(cardioMinutes: 70), [me, friend])?.me.minutes == 70)
        let next = self.race(
            .minutes, on: ("2026-12-28", "2027-01-03"), own: OwnWeek(cardioMinutes: 70), [member("me"), member("r")])
        #expect(next?.me.minutes == 0, "next week starts at none")
    }

    @Test("every kind is picked from lifting or cardio, once")
    func sections() {
        #expect(Race.Kind.lifting + Race.Kind.cardio == Race.Kind.allCases)
    }

    @Test("the climb counts sets of each person's own plan, never past it, and only when both are counted")
    func sets() throws {
        var (me, friend) = (member("me", days: (2, 3)), member("r", days: (1, 4)))
        (me.sets, me.plannedSets) = (20, 40)
        #expect(race(.week, [me, friend])?.me.sets == nil, "half a comparison is none")
        (friend.sets, friend.plannedSets) = (30, 30)
        let race = try #require(race(.week, [me, friend]))
        #expect(race.me.share == 0.5 && race.friend.share == 1)
        #expect(self.race(own: OwnWeek(sets: 26), [me, friend])?.me.sets?.done == 26, "the phone knows first")
        #expect(self.race(own: OwnWeek(sets: 60), [me, friend])?.me.sets?.done == 40)
    }

    @Test("a lift nobody has gained on yet has no lines to draw")
    func startOfLift() throws {
        var race = try #require(race(.duel, [member("me"), member("r")]))
        #expect(race.sides.allSatisfy { !$0.hasGained })
        race.friend.gains = Race.Side.gains([0, -1], days: 28, through: 0.4)
        #expect(!race.friend.hasGained, "a slip stays on the start line")
        race.me.gains = Race.Side.gains([0, 1.5], days: 28, through: 0.4)
        #expect(race.me.hasGained)
    }

    @Test("one lift runs from the same start to each week's gain, the last point today")
    func gains() {
        let points = Race.Side.gains([1, 2, 3], days: 28, through: 0.6)
        #expect(points.map(\.along) == [0, 0.25, 0.5, 0.6])
        #expect(points.map(\.gain) == [0, 1, 2, 3])
        #expect(Race.Side.gains(nil, days: 28, through: 0.6) == [.start])
        #expect(Race.Side.gains([1], days: 28, through: 3).last?.along == 1)
    }
}
