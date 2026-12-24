import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Where a lifter stands on a lift")
struct LiftStandingTests {
    static let bench = "barbell-bench-press"
    static let details = LifterDetails(sex: "male", bodyweightLb: 180, birthYear: 1995, year: 2026)

    static func set(_ e1rm: Double, day: String = "2026-12-20") -> LiftStrength.LevelSet {
        .init(loadLb: 200, reps: 5, rpe: 8, e1rmLb: e1rm, localDate: day)
    }

    static func lift(_ id: String = bench, _ change: (inout OwnStrength.Lift) -> Void = { _ in }) -> OwnStrength.Lift {
        var lift = OwnStrength.Lift(id: id, lastDay: "2026-12-20")
        change(&lift)
        return lift
    }

    static func standing(
        _ own: OwnStrength.Lift?, details: LifterDetails = details, tab: FriendsTabRecord = .empty
    ) -> LiftStanding {
        LiftStanding(own?.id ?? bench, own: own, details: details, tab: tab)
    }

    private func tab(gains: [StrengthBoardRecord] = []) -> FriendsTabRecord {
        let people = [("me", "Sam", true), ("jo", "Jo Park", false)].map { id, name, me in
            FriendRecord(athleteID: id, displayName: name, me: me)
        }
        let rows = [
            StrengthRowRecord(athleteID: "jo", displayName: "Jo Park", me: false, level: "novice", gainPct: 2),
            StrengthRowRecord(athleteID: "me", displayName: "Sam", me: true, level: "novice", gainPct: 4),
        ]
        return FriendsTabRecord(
            people: people, latest: [], strength: [.init(exerciseID: Self.bench, rows: rows)], gains: gains)
    }

    @Test("a hard set gives a level, worked out on the phone with no friends")
    func level() {
        let standing = Self.standing(Self.lift { $0.levelSet = Self.set(230) })
        #expect(standing.level == 2)
        #expect(standing.bars.count == 5)
        #expect(standing.rows.map(\.me) == [true] && standing.friends.isEmpty)
        #expect(standing.standers.map(\.level) == [2])
    }

    @Test("a level gone up today says where from, and one that stayed doesn't")
    func up() {
        let moved = Self.standing(
            Self.lift {
                $0.levelSet = Self.set(230)
                $0.before = Self.set(200)
            })
        guard case .level(_, _, let from) = moved.reading else {
            Issue.record("no level")
            return
        }
        #expect(from == .novice)
        let same = Self.standing(
            Self.lift {
                $0.levelSet = Self.set(230)
                $0.before = Self.set(225)
            })
        guard case .level(_, _, let none) = same.reading else {
            Issue.record("no level")
            return
        }
        #expect(none == nil)
    }

    @Test("missing sex or body weight asks for them first; the year they were born is optional")
    func missing() {
        let own = Self.lift { $0.levelSet = Self.set(230) }
        #expect(Self.standing(own, details: LifterDetails()).reading == .details)
        #expect(Self.standing(own, details: LifterDetails(sex: "male")).reading == .details)
        #expect(Self.standing(own, details: LifterDetails(sex: "male", bodyweightLb: 180)).level == 2)
    }

    @Test("someone who picked Other sees how much stronger they got, never a request for details")
    func other() {
        let standing = Self.standing(Self.lift(), details: LifterDetails(sex: "other"))
        #expect(standing.reading == .gains && standing.bars.isEmpty)
    }

    @Test("a set with no RPE is one tap away, and nothing hard enough waits for one")
    func waiting() {
        let ask = OwnStrength.Unrated(setID: "set_1", loadLb: 115, reps: 7, localDate: "2026-12-20")
        #expect(Self.standing(Self.lift { $0.ask = ask }).reading == .rate(ask))
        #expect(Self.standing(nil).reading == .hardSet)
    }

    @Test("a lift without levels has gains, with friends' from the server")
    func gains() {
        let row = StrengthRowRecord(athleteID: "jo", displayName: "Jo Park", me: false, level: nil, gainPct: 6)
        let standing = Self.standing(
            Self.lift("leg-press") { $0.gain = 9 }, tab: tab(gains: [.init(exerciseID: "leg-press", rows: [row])]))
        #expect(standing.reading == .gains)
        #expect(standing.rows.map(\.gainPct) == [9, 6])
        #expect(standing.standers.isEmpty)
    }

    @Test("the lifter comes first, at this phone's level and not the server's older one")
    func rows() {
        let standing = Self.standing(Self.lift { $0.levelSet = Self.set(230) }, tab: tab())
        #expect(standing.rows.map(\.athleteID) == ["me", "jo"])
        #expect(standing.rows.first?.level == "intermediate")
        #expect(standing.rows.first?.gainPct == 4)
        #expect(standing.standers.map(\.level) == [2, 1])
        #expect(standing.people(on: 1).map(\.athleteID) == ["jo"])
    }
}
