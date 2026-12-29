import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import History

@MainActor
@Suite("A friend's lift")
struct FriendLiftTests {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func date(_ ago: Int) -> Date { now.addingTimeInterval(Double(-ago) * 86_400) }

    private func riley(_ days: [(ago: Int, gain: Double)], weights: Bool = false, sets: [Int]? = nil)
        -> FriendLiftHistoryRecord
    {
        FriendLiftHistoryRecord(
            athleteID: "ath_riley", displayName: "Riley Chen", weights: weights, level: "advanced", gainPct: 4,
            times: days.count,
            days: days.map { day in
                FriendLiftDayRecord(
                    localDate: LocalDate.string(for: date(day.ago)), gainPct: day.gain,
                    e1rmLb: weights ? 250 + day.gain : nil,
                    topSet: weights ? FriendLiftRecord.TopSet(loadLb: 200 + day.gain, reps: 6, rpe: 8) : nil,
                    sets: sets.map { reps in
                        reps.map { FriendLiftRecord.TopSet(loadLb: 200 + day.gain, reps: $0, rpe: 8) }
                    })
            })
    }

    @Test("weights show as weight when the friend shares them")
    func weights() {
        let lift = FriendLift(
            riley([(21, 0), (14, 5), (7, 10)], weights: true), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .weight)
        #expect(lift.theirs.dots.map(\.value) == [200, 205, 210])
        #expect(lift.days.isEmpty)
        #expect(lift.level == .advanced)
    }

    @Test("hidden weights say which way it moved, with no percent and no weight anywhere")
    func hidden() {
        let lift = FriendLift(riley([(21, 0), (14, 5), (7, 10)]), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .gain)
        #expect(lift.theirs.dots.map(\.value) == [0, 5, 10])
        #expect(lift.history == nil)
        #expect(LiftSkyWords(lift.theirs).number == "Stronger")
        #expect(LiftSkyWords(lift.theirs).change == .note(LiftGain.sinceText(date(21))))
        #expect(LiftSkyWords(lift.theirs).unit == nil)
    }

    @Test("hidden weights list as the lifter's own workouts do, each against the one before, without the sets")
    func hiddenRows() {
        let days = riley([(70, 0), (39, 2.5), (35, -1.6), (7, 0), (0, 0)])
        let rows = SessionRows.rows(FriendLift(days, since: .distantPast, now: now).days)
        #expect(rows.map(\.change?.text) == ["Same", "Stronger", "Lower", "Stronger", "First"], "newest first")
        #expect(rows.map(\.weeksOff) == [nil, 4, nil, 4, nil])
        #expect(rows.allSatisfy { $0.line == nil })
    }

    @Test("shared weights list every set, the way the lifter's own workouts do")
    func everySet() throws {
        let lift = FriendLift(riley([(14, 0), (7, 5)], weights: true, sets: [6, 6, 5]), since: .distantPast, now: now)
        let rows = SessionRows.rows(try #require(lift.history), exerciseID: "back-squat")
        #expect(rows.map(\.line?.text) == ["205 lb × 6, 6, 5", "200 lb × 6, 6, 5"])
        #expect(rows.map(\.change?.text) == ["+5 lb", "First"])
    }

    @Test("strength level with the first workout reads as the same")
    func level() {
        let lift = FriendLift(riley([(50, 0), (39, 2.5), (35, -1.6), (0, 0)]), since: .distantPast, now: now)
        #expect(LiftSkyWords(lift.theirs).number == "Same")
        #expect(lift.theirs.dots.first.map { LiftSkyWords(lift.theirs, touched: $0).number } == "First")
    }

    @Test("one workout reads as the first")
    func one() {
        let lift = FriendLift(riley([(7, 0)]), since: .distantPast, now: now)
        #expect(LiftSkyWords(lift.theirs).number == "First")
    }

    @Test("a shorter range counts from its own first workout")
    func shorterRange() {
        let lift = FriendLift(riley([(100, 0), (30, 10), (7, 21)]), since: date(40), now: now)
        #expect(lift.theirs.dots.map(\.value) == [0, 10])
    }
}
