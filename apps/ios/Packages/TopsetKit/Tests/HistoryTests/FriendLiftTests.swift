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
        #expect(lift.workouts.map(\.sets?.text) == ["210 lb × 6", "205 lb × 6", "200 lb × 6"], "newest first")
        #expect(lift.workouts.allSatisfy { $0.gain == nil })
        #expect(lift.progress == nil)
        #expect(lift.level == .advanced)
    }

    @Test("hidden weights show as percent, and no weight anywhere")
    func percent() {
        let lift = FriendLift(riley([(21, 0), (14, 5), (7, 10)]), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .gain)
        #expect(lift.theirs.dots.map(\.value) == [0, 5, 10])
        #expect(lift.workouts.map(\.gain) == ["+10%", "+5%", "First"])
        #expect(lift.workouts.allSatisfy { $0.sets == nil })
        #expect(lift.history == nil)
        #expect(lift.progress?.hasPrefix("Strength up 10% since ") == true)
        #expect(lift.theirs.now.map(lift.theirs.measure.number) == "+10%")
        #expect(lift.theirs.measure.unit(10) == nil)
    }

    @Test("shared weights list every set, the way the lifter's own workouts do")
    func everySet() throws {
        let lift = FriendLift(riley([(14, 0), (7, 5)], weights: true, sets: [6, 6, 5]), since: .distantPast, now: now)
        #expect(lift.workouts.map(\.sets?.text) == ["205 lb × 6, 6, 5", "200 lb × 6, 6, 5"])
        let rows = SessionRows.rows(try #require(lift.history), exerciseID: "back-squat")
        #expect(rows.map(\.line.text) == ["205 lb × 6, 6, 5", "200 lb × 6, 6, 5"])
        #expect(rows.map(\.change.text) == ["+5 lb", "First"])
    }

    @Test("strength level with the first workout says so in words, never 0%")
    func level() {
        let lift = FriendLift(riley([(50, 0), (39, 2.5), (35, -1.6), (0, 0)]), since: .distantPast, now: now)
        #expect(lift.workouts.map(\.gain) == ["Same", "-1.6%", "+2.5%", "First"])
        #expect(lift.progress?.hasPrefix("Same strength since ") == true)
        #expect(SkyWords(lift.theirs).number == "Same")
        #expect(lift.theirs.dots.first.map { SkyWords(lift.theirs, touched: $0).number } == "First")
    }

    @Test("one workout reads as the first")
    func one() {
        let lift = FriendLift(riley([(7, 0)]), since: .distantPast, now: now)
        #expect(SkyWords(lift.theirs).number == "First")
        #expect(lift.progress == nil)
    }

    @Test("a shorter range counts percent from its own first workout")
    func shorterRange() {
        let lift = FriendLift(riley([(100, 0), (30, 10), (7, 21)]), since: date(40), now: now)
        #expect(lift.theirs.dots.map(\.value) == [0, 10])
    }
}
