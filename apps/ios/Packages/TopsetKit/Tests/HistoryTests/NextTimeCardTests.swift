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
        #expect(NextTimeCard.target(stats) == "200 × 8")
    }

    @Test("the rule's reps stand inside the next day's range, and give way outside it")
    func nextDayRange() {
        #expect(NextTimeCard.target(stats, opening: opening(200, 6, 8)) == "200 × 8")
        #expect(NextTimeCard.target(stats, opening: opening(200, 4, 6)) == "200 × 4\u{2013}6")
    }

    @Test("a lighter deload load goes with the day's own range")
    func deload() {
        #expect(NextTimeCard.target(stats, opening: opening(180, 6, 8)) == "180 × 6\u{2013}8")
    }
}
