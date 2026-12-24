import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import History

@MainActor
@Suite("A friend's lift beside your own")
struct FriendLiftTests {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func date(_ ago: Int) -> Date { now.addingTimeInterval(Double(-ago) * 86_400) }

    private func own(_ loads: [(ago: Int, load: Double)]) -> ExerciseHistory {
        ExerciseHistory(
            loads.map {
                (
                    id: "own\($0.ago)", date: date($0.ago),
                    sets: [SetInput(type: .working, loadLb: $0.load, reps: 5, rpe: 8)]
                )
            }, traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral))
    }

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

    @Test("weights show as weight for both when the friend shares them")
    func weights() {
        let lift = FriendLift(
            riley([(21, 0), (14, 5), (7, 10)], weights: true), own: own([(20, 100), (6, 110)]), since: .distantPast,
            now: now)
        #expect(lift.theirs.measure == .weight)
        #expect(lift.theirs.dots.map(\.value) == [200, 205, 210])
        #expect(lift.own?.dots.map(\.value) == [100, 110])
        #expect(lift.lastTime == "210 lb × 6")
        #expect(lift.level == "Advanced")
    }

    @Test("hidden weights show as percent for both, and no weight anywhere")
    func percent() {
        let lift = FriendLift(
            riley([(21, 0), (14, 5), (7, 10)]), own: own([(20, 100), (6, 110)]), since: .distantPast, now: now)
        #expect(lift.theirs.measure == .gain)
        #expect(lift.theirs.dots.map(\.value) == [0, 5, 10])
        #expect(lift.own?.dots.first?.value == 0)
        #expect(abs((lift.own?.dots.last?.value ?? 0) - 10) < 1.5, "est. max is rounded, so the percent is near")
        #expect(lift.lastTime == nil)
        #expect(lift.theirs.now.map(lift.theirs.measure.number) == "+10%")
        #expect(lift.theirs.measure.unit(10) == nil)
    }

    @Test("a shorter range counts percent from its own first workout, for both")
    func shorterRange() {
        let lift = FriendLift(
            riley([(100, 0), (30, 10), (7, 21)]), own: own([(100, 50), (28, 100), (6, 105)]), since: date(40), now: now)
        #expect(lift.theirs.dots.map(\.value) == [0, 10])
        #expect(lift.own?.dots.count == 2)
        #expect(abs((lift.own?.dots.last?.value ?? 0) - 5) < 1.5)
    }

    @Test("a lifter who never did the lift still sees the friend's")
    func onlyTheirs() {
        let lift = FriendLift(riley([(7, 0)]), own: own([]), since: .distantPast, now: now)
        #expect(lift.own == nil)
        #expect(lift.theirs.dots.count == 1)
    }

    @Test("the line under the chart says what is grey, and why it is in percent")
    func note() {
        #expect(FriendLiftPage.note("Riley", weights: true, own: false) == nil)
        #expect(FriendLiftPage.note("Riley", weights: true, own: true) == "Your own dots are grey.")
        #expect(
            FriendLiftPage.note("Riley", weights: false, own: true)
                == "Your own dots are grey. Riley keeps weights private, so this is in percent.")
    }
}
