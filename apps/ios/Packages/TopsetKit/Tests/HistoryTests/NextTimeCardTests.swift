import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Next time card")
struct NextTimeCardTests {
    /// The rule asks for 200 × 8 after a light day.
    private let stats: ExerciseStats = {
        let stats = ExerciseStats(exerciseID: "barbell-bench-press", name: "", performedAt: .now)
        stats.nextLoadLb = 200
        stats.nextRepsMin = 8
        stats.nextRepsMax = 8
        return stats
    }()

    private func opening(_ load: Double, _ min: Double, _ max: Double) -> NextOpening {
        NextOpening(loadLb: load, reps: Bounds(min: min, max: max), because: "")
    }

    @Test("with no program it shows the rule's target")
    func rule() {
        #expect(NextTimeCard.target(stats) == "200 lb × 8")
    }

    @Test("the first time it is the program's weight and reps, else a light weight")
    func first() {
        #expect(NextTimeCard.first(opening(135, 8, 10)).target == "135 lb × 8–10")
        let unloaded = NextTimeCard.first(NextOpening(loadLb: nil, reps: Bounds(min: 8, max: 10), because: ""))
        #expect(unloaded.target == "8–10 reps")
        #expect(unloaded.because == "Start light. Your first sets find your weight.")
        #expect(NextTimeCard.first(nil).target == "A light weight")
    }

    @Test("the rule's reps stand inside the next day's range, and give way outside it")
    func nextDayRange() {
        #expect(NextTimeCard.target(stats, opening: opening(200, 6, 8)) == "200 lb × 8")
        #expect(NextTimeCard.target(stats, opening: opening(200, 4, 6)) == "200 lb × 4\u{2013}6")
    }

    @Test("a lighter deload load goes with the day's own range")
    func deload() {
        #expect(NextTimeCard.target(stats, opening: opening(180, 6, 8)) == "180 lb × 6\u{2013}8")
    }

    @Test("a hold asks for its time, with the weight when there is some")
    func hold() {
        let plank = ExerciseStats(exerciseID: "plank", name: "", performedAt: .now)
        plank.nextSecondsMin = 55
        plank.nextSecondsMax = 60
        #expect(NextTimeCard.target(plank) == "0:55 hold")
        plank.nextLoadLb = 25
        #expect(NextTimeCard.target(plank) == "25 lb × 0:55")
    }

    @Test("the first hold starts where a workout would, unless a program plans it")
    func firstHold() throws {
        let start = try #require(NextTimeCard.start(Catalog.exercise("plank"), opening: nil))
        #expect(start.target.hasSuffix(" hold"))
        #expect(start.because == "Your first sets show where to build from.")
        #expect(NextTimeCard.start(Catalog.exercise("plank"), opening: opening(0, 1, 1)) == nil)
        #expect(NextTimeCard.start(Catalog.exercise("barbell-bench-press"), opening: nil) == nil)
    }
}
