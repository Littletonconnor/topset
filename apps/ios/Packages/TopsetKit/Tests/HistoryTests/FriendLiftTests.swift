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

    private func riley(_ days: [(ago: Int, gain: Double)], weights: Bool = false) -> FriendLiftHistoryRecord {
        FriendLiftHistoryRecord(
            athleteID: "ath_riley", displayName: "Riley Chen", weights: weights, level: "advanced", gainPct: 4,
            times: days.count,
            days: days.map { day in
                FriendLiftDayRecord(
                    localDate: LocalDate.string(for: date(day.ago)), gainPct: day.gain,
                    e1rmLb: weights ? 250 + day.gain : nil,
                    topSet: weights ? FriendLiftRecord.TopSet(loadLb: 200 + day.gain, reps: 6, rpe: 8) : nil)
            })
    }

    @Test("weights show as weight when the friend shares them")
    func weights() {
        let lift = FriendLift(
            riley([(21, 0), (14, 5), (7, 10)], weights: true), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .weight)
        #expect(lift.theirs.dots.map(\.value) == [200, 205, 210])
        #expect(lift.workouts.map(\.topSet?.text) == ["210 lb × 6", "205 lb × 6", "200 lb × 6"], "newest first")
        #expect(lift.workouts.allSatisfy { $0.gain == nil })
        #expect(FriendLiftWorkouts.detail(lift.workouts) == nil)
        #expect(lift.level == .advanced)
    }

    @Test("hidden weights show as percent, and no weight anywhere")
    func percent() {
        let lift = FriendLift(riley([(21, 0), (14, 5), (7, 10)]), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .gain)
        #expect(lift.theirs.dots.map(\.value) == [0, 5, 10])
        #expect(lift.workouts.map(\.gain) == ["+10%", "+5%", "0%"])
        #expect(lift.workouts.allSatisfy { $0.topSet == nil })
        #expect(FriendLiftWorkouts.detail(lift.workouts)?.hasPrefix("Strength since ") == true)
        #expect(lift.theirs.now.map(lift.theirs.measure.number) == "+10%")
        #expect(lift.theirs.measure.unit(10) == nil)
    }

    @Test("a shorter range counts percent from its own first workout")
    func shorterRange() {
        let lift = FriendLift(riley([(100, 0), (30, 10), (7, 21)]), since: date(40), now: now)
        #expect(lift.theirs.dots.map(\.value) == [0, 10])
    }
}
